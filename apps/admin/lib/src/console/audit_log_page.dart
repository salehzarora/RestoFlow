/// The Platform Console AUDIT LOG page (ADMIN-125C.2).
///
/// Consumes `public.platform_admin_audit_search` — a KEYSET-paged read of the
/// append-only platform-admin audit trail.
///
/// Keyset, not offset, and the UI follows suit: there is a "load more" that
/// grows one list, not previous/next page buttons. That is not a styling choice.
/// The log is append-only and grows while it is being read, so an offset page 2
/// taken a minute after page 1 would silently skip rows that page 1 pushed down.
///
/// The projection is deliberately narrow: occurred-at, action, reason, and the
/// actor / target as SHORTENED IDs. The `details` jsonb is never returned by the
/// server and is not modelled here, and actor ids are NOT resolved to people —
/// putting operator emails on a shared console screen is a PII decision that
/// belongs to its own ticket, not a side effect of building a log viewer.
///
/// Opening this page writes its OWN `platform.audit.search` row. That is
/// correct — a platform read is a platform event — so the newest row an operator
/// sees is often their own arrival.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/console_models.dart';
import '../state/platform_admin_providers.dart';
import 'console_widgets.dart';
import 'hub_widgets.dart';

/// The audit actions the console offers as a filter. A fixed list of the actions
/// THIS console and its predecessor emit — an unknown action simply matches
/// nothing, and the unfiltered view still shows every row whatever its action.
const _actions = <String, (String, String, String)>{
  'platform.console.overview': (
    'عرض النظرة العامة',
    'צפייה בסקירה',
    'View overview',
  ),
  'platform.subscribers.list': (
    'تصفّح المشتركين',
    'עיון במנויים',
    'List subscribers',
  ),
  'platform.subscriber.detail': (
    'عرض تفاصيل مشترك',
    'צפייה בפרטי מנוי',
    'View subscriber',
  ),
  'platform.restaurants.list': (
    'تصفّح المطاعم',
    'עיון במסעדות',
    'List restaurants',
  ),
  'platform.restaurant.operations.read': (
    'عرض مبيعات المطاعم',
    'צפייה במכירות המסעדות',
    'View restaurant sales',
  ),
  'platform.operations.read': (
    'مراجعة نشاط الفروع والأجهزة',
    'פעילות סניפים ומכשירים',
    'Branch and device activity',
  ),
  'platform.support.start': (
    'بدء جلسة دعم',
    'תחילת סשן תמיכה',
    'Start support session',
  ),
  'platform.support.exchange': (
    'فتح جلسة الدعم في لوحة المطعم',
    'פתיחת סשן תמיכה בלוח הבקרה',
    'Open support session in dashboard',
  ),
  'platform.support.read.dashboard': (
    'عرض لوحة المطعم للدعم',
    'צפייה בלוח המסעדה לתמיכה',
    'View dashboard for support',
  ),
  'platform.support.end': (
    'إنهاء جلسة دعم',
    'סיום סשן תמיכה',
    'End support session',
  ),
  'platform.audit.search': (
    'البحث في سجل التدقيق',
    'חיפוש ביומן הביקורת',
    'Search audit log',
  ),
  'platform.org.plan_set': (
    'تغيير باقة المؤسسة',
    'שינוי תוכנית הארגון',
    'Change organization plan',
  ),
  'platform.organizations.list': (
    'تصفّح المؤسسات',
    'עיון בארגונים',
    'List organizations',
  ),
  'platform.organization.read': (
    'عرض بيانات مؤسسة',
    'צפייה בנתוני ארגון',
    'Read organization',
  ),
  'platform.organizations.overview': (
    'عرض ملخص المؤسسات',
    'סקירת ארגונים',
    'View organization summary',
  ),
  'platform.organization.detail': (
    'عرض تفاصيل مؤسسة',
    'צפייה בפרטי ארגון',
    'View organization details',
  ),
  'platform.audit.read': (
    'عرض سجل التدقيق',
    'צפייה ביומן הביקורת',
    'Read audit log',
  ),
};

String _actionLabel(BuildContext context, String key) {
  final names = _actions[key];
  return names == null ? key : context.tr(names.$1, names.$2, names.$3);
}

class ConsoleAuditLogPage extends ConsumerWidget {
  const ConsoleAuditLogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(auditFilterProvider);
    final feed = ref.watch(auditFeedProvider);

    void setFilter(AuditQuery next) =>
        ref.read(auditFilterProvider.notifier).state = next;

    final filters = ConsoleFilterBar(
      isFiltered:
          filter.action != null ||
          filter.targetOrganizationId != null ||
          filter.from != null ||
          filter.to != null,
      onClear: () => setFilter(const AuditQuery()),
      children: [
        _ActionFilter(
          value: filter.action,
          onChanged: (value) =>
              setFilter(filter.copyWith(action: value).resetToFirstPage()),
        ),
        if (filter.targetOrganizationId case final target?)
          InputChip(
            avatar: const Icon(Icons.domain_outlined, size: 17),
            label: Text(
              _auditReference(l10n.adminAuditTargetLabel, shortId(target)),
            ),
            onDeleted: () => setFilter(
              filter.copyWith(targetOrganizationId: null).resetToFirstPage(),
            ),
          ),
        _AuditDateField(
          fieldKey: const Key('audit-from'),
          label: l10n.adminAuditFrom,
          value: filter.from,
          other: filter.to,
          onChanged: (value) =>
              setFilter(filter.copyWith(from: value).resetToFirstPage()),
        ),
        _AuditDateField(
          fieldKey: const Key('audit-to'),
          label: l10n.adminAuditTo,
          value: filter.to,
          other: filter.from,
          // The server treats the range as INCLUSIVE, so an end date is pushed
          // to the end of that day — otherwise "to 2026-06-28" would drop
          // everything that happened on the 28th.
          endOfDay: true,
          onChanged: (value) =>
              setFilter(filter.copyWith(to: value).resetToFirstPage()),
        ),
      ],
    );

    final Widget body;
    if (feed.isLoading) {
      body = const Padding(
        padding: EdgeInsets.only(top: RestoflowSpacing.xl),
        child: ConsoleLoading(),
      );
    } else if (feed.isEmpty && feed.error != null) {
      body = Padding(
        padding: const EdgeInsets.only(top: RestoflowSpacing.xl),
        child: ConsoleErrorView(
          error: feed.error!,
          onRetry: () => ref.read(auditFeedProvider.notifier).refresh(),
        ),
      );
    } else if (feed.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.only(top: RestoflowSpacing.xl),
        child: ConsoleEmpty(
          stateKey: const Key('audit-empty'),
          message: l10n.adminNoAuditEvents,
        ),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HubPanel(
            key: const Key('audit-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final event in feed.events) ...[
                  if (event != feed.events.first)
                    const Divider(color: divider, height: 1),
                  AuditEventTile(
                    key: Key('audit-row-${event.id}'),
                    event: event,
                  ),
                ],
              ],
            ),
          ),
          // A failed "load more" keeps the rows already on screen and reports
          // the failure beside them: throwing away a page the operator is
          // reading is a worse answer than a partial list.
          if (feed.error != null) ...[
            const SizedBox(height: RestoflowSpacing.md),
            RestoflowNoticeBanner(
              key: const Key('audit-load-more-failed'),
              tone: RestoflowTone.danger,
              body: l10n.adminError,
            ),
          ],
          if (feed.hasMore) ...[
            const SizedBox(height: RestoflowSpacing.md),
            Center(
              child: OutlinedButton.icon(
                key: const Key('audit-load-more'),
                onPressed: feed.isLoadingMore
                    ? null
                    : () => ref.read(auditFeedProvider.notifier).loadMore(),
                icon: feed.isLoadingMore
                    ? const SizedBox(
                        width: RestoflowIconSizes.sm,
                        height: RestoflowIconSizes.sm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.expand_more,
                        size: RestoflowIconSizes.sm,
                      ),
                label: Text(l10n.adminLoadMore),
              ),
            ),
          ],
        ],
      );
    }

    return ConsolePage(
      title: l10n.adminNavAuditLog,
      subtitle: context.tr(
        'سجل دخول المشغّلين إلى بيانات المنصة وجلسات الدعم. الأوقات معروضة بالتوقيت العالمي UTC.',
        'צפייה בנתוני הפלטפורמה ובפעולות התמיכה של המפעילים. השעות מוצגות לפי UTC.',
        'Operator reads and support sessions. Times are shown in UTC.',
      ),
      icon: Icons.receipt_long_outlined,
      children: [
        HubPanel(child: filters),
        const SizedBox(height: RestoflowSpacing.lg),
        body,
      ],
    );
  }
}

/// Keep the actual action code visible for support and filter on that exact
/// value, even when the primary label is translated.
class _ActionFilter extends StatelessWidget {
  const _ActionFilter({required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = [
      null,
      ..._actions.keys,
      if (value != null && !_actions.containsKey(value)) value,
    ];
    return SizedBox(
      width: 304,
      child: DropdownButtonFormField<String?>(
        key: const Key('audit-action-filter'),
        initialValue: value,
        isExpanded: true,
        itemHeight: null,
        decoration: InputDecoration(
          labelText: l10n.adminAuditActionLabel,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        selectedItemBuilder: (context) => [
          for (final key in options)
            Text(
              key == null ? l10n.adminFilterAll : _actionLabel(context, key),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
        items: [
          for (final key in options)
            DropdownMenuItem<String?>(
              value: key,
              child: key == null
                  ? Text(l10n.adminFilterAll)
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_actionLabel(context, key)),
                          Text(
                            key,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(color: steel, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class AuditEventTile extends StatelessWidget {
  const AuditEventTile({required this.event, this.scoped = false, super.key});

  final AuditEvent event;
  final bool scoped;

  @override
  Widget build(BuildContext context) {
    final target = event.targetShortId;
    final l10n = AppLocalizations.of(context);
    final support = event.action.startsWith('platform.support.');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _actionLabel(context, event.action),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              if (_actions.containsKey(event.action))
                RestoflowStatusPill(
                  label: event.action,
                  tone: support ? RestoflowTone.info : RestoflowTone.neutral,
                  icon: support ? Icons.support_agent : null,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            event.reason,
            style: const TextStyle(color: steel, fontSize: 13),
          ),
          smallGap,
          DefaultTextStyle(
            style: const TextStyle(
              color: steel,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(event.occurredAtLabel, textDirection: TextDirection.ltr),
                Text(
                  _auditReference(
                    l10n.adminAuditActorLabel,
                    event.actorShortId,
                  ),
                ),
                if (!scoped)
                  Text(
                    target == null
                        ? l10n.adminAuditPlatformWide
                        : _auditReference(l10n.adminAuditTargetLabel, target),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A plain `YYYY-MM-DD` bound for the audit range.
///
/// The date picker and typed ISO dates both use UTC day boundaries.
class _AuditDateField extends StatefulWidget {
  const _AuditDateField({
    required this.label,
    required this.value,
    required this.other,
    required this.onChanged,
    this.fieldKey,
    this.endOfDay = false,
  });

  final String label;
  final String? value;
  final String? other;
  final ValueChanged<String?> onChanged;
  final Key? fieldKey;

  /// True for the inclusive upper bound (pushes to `T23:59:59Z`).
  final bool endOfDay;

  @override
  State<_AuditDateField> createState() => _AuditDateFieldState();
}

class _AuditDateFieldState extends State<_AuditDateField> {
  String? _error;
  late final TextEditingController _controller = TextEditingController(
    text: _dayOf(widget.value),
  );

  static String _dayOf(String? iso) =>
      iso != null && iso.length >= 10 ? iso.substring(0, 10) : '';

  @override
  void didUpdateWidget(covariant _AuditDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = _dayOf(widget.value);
    if (incoming != _dayOf(oldWidget.value)) {
      _error = null;
      _controller.text = incoming;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = null);
      widget.onChanged(null);
      return;
    }
    final parsed = DateTime.tryParse(text);
    final labels = MaterialLocalizations.of(context);
    if (parsed == null ||
        parsed.year < 1 ||
        dateLabelOf(parsed.toIso8601String()) != text) {
      setState(() => _error = labels.invalidDateFormatLabel);
      return;
    }
    final other = _dayOf(widget.other);
    if (other.isNotEmpty &&
        (widget.endOfDay
            ? text.compareTo(other) < 0
            : text.compareTo(other) > 0)) {
      setState(() => _error = labels.invalidDateRangeLabel);
      return;
    }
    setState(() => _error = null);
    widget.onChanged(
      widget.endOfDay ? '${text}T23:59:59Z' : '${text}T00:00:00Z',
    );
  }

  Future<void> _pickDay() async {
    final other = DateTime.tryParse(_dayOf(widget.other));
    final first = widget.endOfDay && other != null ? other : DateTime(1);
    final last = !widget.endOfDay && other != null
        ? other
        : DateTime(9999, 12, 31);
    final date =
        DateTime.tryParse(_dayOf(widget.value)) ?? DateTime.now().toUtc();
    final day = DateTime(date.year, date.month, date.day);
    final picked = await showDatePicker(
      context: context,
      helpText: widget.label,
      initialDate: day.isBefore(first)
          ? first
          : day.isAfter(last)
          ? last
          : day,
      firstDate: first,
      lastDate: last,
    );
    if (!mounted || picked == null) return;
    _controller.text = dateLabelOf(picked.toIso8601String());
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 198,
      child: TextField(
        key: widget.fieldKey,
        controller: _controller,
        textDirection: TextDirection.ltr,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          suffixIcon: IconButton(
            onPressed: _pickDay,
            tooltip: MaterialLocalizations.of(context).datePickerHelpText,
            icon: const Icon(Icons.calendar_month_outlined, size: 19),
          ),
          errorText: _error,
          labelText: widget.label,
          hintText: 'YYYY-MM-DD',
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

String _auditReference(String label, String id) => '$label: $id';
