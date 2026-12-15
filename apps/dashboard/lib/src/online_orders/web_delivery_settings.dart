import 'package:flutter/material.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart'
    show SyncTransportException;
import 'package:restoflow_l10n/restoflow_l10n.dart' show dashboardDecimal;

import 'online_order_settings_repository.dart';

typedef _Json = Map<String, dynamic>;
typedef _Translate = String Function(String ar, String he, String en);

String _digits(String input) => input.trim().replaceAllMapped(
  RegExp('[٠-٩۰-۹]'),
  (m) => (m[0]!.codeUnitAt(0) & 15).toString(),
);

int? deliveryMinor(String text) {
  final parts = _digits(text).replaceAll(RegExp('[٫,]'), '.');
  if (!RegExp(r'^[0-9]{1,6}(\.[0-9]{1,2})?$').hasMatch(parts)) return null;
  final values = parts.split('.');
  final amount =
      int.parse(values.first) * 100 +
      (values.length > 1 ? int.parse(values.last.padRight(2, '0')) : 0);
  return amount <= 10000000 ? amount : null;
}

// A comma is a decimal separator during entry. Group only read-only labels.
String _moneyInput(int n) => n % 100 == 0
    ? (n ~/ 100).toString()
    : '${n ~/ 100}.${(n % 100).toString().padLeft(2, '0')}';
String _money(int n) => dashboardDecimal(_moneyInput(n));
String _normalize(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Mounted for one authorized membership + branch. Load only when expanded.
class WebDeliverySettings extends StatefulWidget {
  const WebDeliverySettings({
    super.key,
    required this.repository,
    required this.branch,
    this.initiallyExpanded = false,
  });
  final SupabaseOnlineOrderSettingsRepository repository;
  final String branch;
  final bool initiallyExpanded;

  static bool hasPendingChanges(GlobalKey key) {
    final state = key.currentState;
    return state is _WebDeliverySettingsState && state.dirty;
  }

  static bool isBusy(GlobalKey key) {
    final state = key.currentState;
    return state is _WebDeliverySettingsState &&
        state.busy &&
        state.saved != null;
  }

  @override
  State<WebDeliverySettings> createState() => _WebDeliverySettingsState();
}

class _WebDeliverySettingsState extends State<WebDeliverySettings> {
  _Json? saved;
  List<_Json> zones = [];
  bool enabled = false,
      busy = false,
      dirty = false,
      blocked = false,
      confirmed = false;
  String? from, to;
  String? error;
  String t(String ar, String he, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };
  bool get owner => saved?['owner'] == true;
  bool get editable => saved?['selected'] == true && owner && !busy && !blocked;

  @override
  void initState() {
    super.initState();
    if (widget.initiallyExpanded) _load();
  }

  Future<void> _load({bool save = false, String? pause}) async {
    if (busy || (blocked && (save || pause != null))) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await widget.repository.deliverySettings(
        revision: saved?['revision'] as String?,
        pause: save ? 'keep' : pause,
        config: save
            ? {
                'enabled': enabled,
                if (enabled && saved?['enabled'] != true)
                  'devices_confirmed': confirmed,
                'starts_at': from,
                'ends_at': to,
                'zones': zones,
              }
            : null,
      );
      if (!mounted) return;
      if (response['ok'] != true) {
        if (response['error'] == 'unauthorized' ||
            response['error'] == 'wrong_branch') {
          saved = null;
          zones = [];
          dirty = false;
        }
        blocked = response['error'] != 'invalid_request';
        error = response['error'] == 'stale'
            ? t(
                'تغيّرت الإعدادات على جهاز آخر. أعد التحميل قبل التعديل.',
                'ההגדרות עודכנו במכשיר אחר. טענו מחדש.',
                'Another device made changes. Reload before editing.',
              )
            : t(
                'تعذّر إتمام العملية. راجع الصلاحية والمناطق وأوقات التوصيل.',
                'לא ניתן להשלים. בדקו הרשאות, אזורים ושעות משלוח.',
                'Could not complete. Check access, zones and delivery hours.',
              );
        return;
      }
      final next = List<_Json>.from(response['zones'] as List);
      final active = response['enabled'] as bool;
      final start = response['starts_at'] as String?;
      final end = response['ends_at'] as String?;
      saved = response;
      zones = next;
      enabled = active;
      from = start;
      to = end;
      dirty = false;
      blocked = false;
      confirmed = false;
      if (save || pause != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'حُفظت إعدادات التوصيل',
                'הגדרות המשלוח נשמרו',
                'Delivery settings saved',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      blocked = true;
      if (!save &&
          pause == null &&
          e is SyncTransportException &&
          (e.code == 'PGRST202' || e.code == '42883') &&
          (e.message?.contains('public.get_web_delivery_settings(') ?? false)) {
        saved = null;
        dirty = false;
        zones = [];
        error = t(
          'إعدادات التوصيل غير متاحة على الخادم بعد. يبقى الاستلام وفق إعدادات الموقع.',
          'הגדרות המשלוח עדיין לא זמינות בשרת. איסוף עצמי נשאר לפי הגדרות האתר.',
          'Delivery settings are not available on the server yet. Website pickup settings still apply.',
        );
        return;
      }
      error = t(
        'تعذّر التأكد من حالة التوصيل. أعد التحميل قبل إجراء أي تعديل.',
        'לא ניתן לאמת את מצב המשלוחים. טענו מחדש לפני שינוי.',
        'Cannot confirm delivery status. Reload before making changes.',
      );
    } finally {
      if (mounted)
        setState(() {
          busy = false;
        });
    }
  }

  Future<bool> _confirm(String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t('رجوع', 'חזרה', 'Back')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  void _change(VoidCallback change) => setState(() {
    change();
    dirty = true;
    error = null;
  });
  Future<void> _zone([_Json? zone]) async {
    final value = await showDialog<_Json>(
      context: context,
      builder: (ctx) => _ZoneEditor(
        t: t,
        zone: zone,
        existing: {
          for (final z in zones)
            if (z != zone) _normalize(z['name'] as String),
        },
      ),
    );
    if (!mounted || value == null || !editable) return;
    _change(() {
      if (zone == null) {
        zones.add(value);
      } else {
        zones[zones.indexOf(zone)] = value;
      }
    });
  }

  Future<void> _time(bool start) async {
    final parts = ((start ? from : to) ?? (start ? '11:00' : '22:00')).split(
      ':',
    );
    final pick = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts.first),
        minute: int.parse(parts.last),
      ),
    );
    if (!mounted || pick == null || !editable) return;
    final text =
        '${pick.hour.toString().padLeft(2, '0')}:${pick.minute.toString().padLeft(2, '0')}';
    _change(() {
      if (start) {
        from = text;
      } else {
        to = text;
      }
    });
  }

  String? _reason(Object? key) => switch (key) {
    'disabled' => t(
      'التوصيل غير مفعّل لهذا الفرع.',
      'המשלוח כבוי בסניף.',
      'Delivery is disabled for this branch.',
    ),
    'ordering_disabled' => t(
      'استقبال طلبات الموقع متوقف للفرع.',
      'הזמנות האתר כבויות בסניף.',
      'Website ordering is off for this branch.',
    ),
    'site_paused' => t(
      'الموقع متوقف مؤقتًا.',
      'האתר מושהה.',
      'The website is paused.',
    ),
    'site_closed' => t(
      'خارج ساعات عمل الموقع.',
      'מחוץ לשעות האתר.',
      'Outside website hours.',
    ),
    'delivery_closed' => t(
      'خارج ساعات التوصيل المحدّدة.',
      'מחוץ לשעות המשלוח.',
      'Outside delivery hours.',
    ),
    'unavailable' => t(
      'راجع جاهزية الفرع والمنيو وإعدادات العملة والضريبة.',
      'בדקו את הגדרות הסניף, התפריט, המטבע והמס.',
      'Check branch, menu, currency and tax settings.',
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final data = saved;
    final needsZone = enabled && !zones.any((z) => z['enabled'] == true);
    final invalidTime =
        (from != null || to != null) &&
        (from == null || to == null || from == to);
    final needsConfirmation = enabled && data?['enabled'] != true;
    final ready =
        editable &&
        dirty &&
        !needsZone &&
        !invalidTime &&
        (!needsConfirmation || confirmed);
    final reload = t('تحديث', 'רענון', 'Reload');
    final paused = data?['paused'] == true;
    final pauseEnd = data?['paused_until'] as String?;
    final active = data?['open_now'] == true;
    final on = t('مفعّل', 'פעיל', 'On'), off = t('معطّل', 'כבוי', 'Off');
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: const Key('delivery-settings'),
        initiallyExpanded: widget.initiallyExpanded,
        maintainState: true,
        leading: Icon(Icons.delivery_dining_outlined, color: colors.primary),
        title: Text(
          t('توصيل طلبات الموقع', 'משלוח הזמנות מהאתר', 'Website delivery'),
        ),
        subtitle: Text(widget.branch),
        onExpansionChanged: (expand) {
          if (expand && !dirty && !busy) _load();
        },
        childrenPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (busy) const LinearProgressIndicator(),
          if (data != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: active
                    ? colors.primaryContainer
                    : colors.surfaceContainerHighest,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    active
                        ? t(
                            'التوصيل متاح الآن',
                            'משלוח זמין כעת',
                            'Delivery available now',
                          )
                        : paused
                        ? t(
                            'التوصيل متوقف مؤقتًا',
                            'המשלוחים מושהים',
                            'Delivery paused',
                          )
                        : t(
                            'التوصيل غير متاح الآن',
                            'משלוחים אינם זמינים כעת',
                            'Delivery unavailable now',
                          ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (paused && pauseEnd != null)
                    Text(
                      pauseEnd.startsWith('2099')
                          ? t('حتى إعادة التفعيل', 'עד לחידוש', 'Until resumed')
                          : t(
                              'حتى $pauseEnd بتوقيت الفرع',
                              'עד $pauseEnd לפי שעון הסניף',
                              'Until $pauseEnd branch time',
                            ),
                    ),
                  if (_reason(data['closed_reason']) case final reason?)
                    Text(reason),
                  if (data['selected'] != true)
                    Text(
                      t(
                        'الموقع غير مربوط بهذا الفرع.',
                        'האתר אינו משויך לסניף זה.',
                        'The website is not linked to this branch.',
                      ),
                    )
                  else ...[
                    Text(
                      t('الاستلام من الفرع • ', 'איסוף עצמי • ', 'Pickup • ') +
                          (data['pickup_enabled'] == true ? on : off),
                    ),
                    if (data['published'] != true)
                      Text(
                        t(
                          'الموقع غير منشور.',
                          'האתר אינו מפורסם.',
                          'Website unpublished.',
                        ),
                      ),
                  ],
                  Text(
                    t(
                      'التوصيل يتبع نشر المنيو وساعات الموقع والسماح بطلباته. يُضبط الاستلام في إعدادات الموقع.',
                      'משלוח כפוף לפרסום, להזמנות ולשעות האתר. איסוף מוגדר בהגדרות האתר.',
                      'Delivery requires a published menu, open hours and website ordering. Manage pickup in website settings.',
                    ),
                  ),
                  if (data['enabled'] == true)
                    Wrap(
                      spacing: 8,
                      children: [
                        if (paused)
                          FilledButton.tonal(
                            onPressed: dirty || busy || blocked
                                ? null
                                : () => _load(pause: 'resume'),
                            child: Text(
                              t(
                                'استئناف التوصيل',
                                'חידוש משלוחים',
                                'Resume delivery',
                              ),
                            ),
                          )
                        else
                          PopupMenuButton<String>(
                            key: const Key('pause-delivery'),
                            enabled: !busy && !dirty && !blocked,
                            onSelected: (v) => _load(pause: v),
                            itemBuilder: (context) => [
                              for (final m in [30, 60, 120])
                                PopupMenuItem(
                                  value: '$m',
                                  child: Text(
                                    t('$m دقيقة', '$m דקות', '$m minutes'),
                                  ),
                                ),
                              PopupMenuItem(
                                value: 'today',
                                child: Text(
                                  t(
                                    'حتى نهاية اليوم',
                                    'עד סוף היום',
                                    'Until end of day',
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'manual',
                                child: Text(
                                  t(
                                    'حتى إعادة التفعيل',
                                    'עד לחידוש ידני',
                                    'Until resumed',
                                  ),
                                ),
                              ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    t(
                                      'إيقاف التوصيل مؤقتًا',
                                      'השהיית משלוחים',
                                      'Pause delivery',
                                    ),
                                    style: TextStyle(
                                      color: !busy && !dirty && !blocked
                                          ? colors.primary
                                          : colors.outline,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Icon(Icons.arrow_drop_down),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            SwitchListTile.adaptive(
              key: const Key('delivery-enabled'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                t('السماح بالتوصيل', 'הפעלת משלוח', 'Enable delivery'),
              ),
              subtitle: Text(
                t(
                  'الدفع عند التسليم. الأسعار شاملة الضريبة وأجرة التوصيل مستقلة عن مبيعات المطعم.',
                  'תשלום במסירה. המחירים כוללים מס ודמי המשלוח נפרדים מהמכירות.',
                  'Pay on delivery. Tax included. Delivery fees are separate from restaurant sales.',
                ),
              ),
              value: enabled,
              onChanged: editable
                  ? (v) => _change(() {
                      enabled = v;
                      confirmed = false;
                    })
                  : null,
            ),
            if (owner) ...[
              Text(
                t(
                  'ساعات التوصيل اليومية بتوقيت الفرع',
                  'שעות משלוח יומיות לפי שעון הסניף',
                  'Daily delivery hours in branch time',
                ),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final start in [true, false])
                    OutlinedButton.icon(
                      onPressed: editable ? () => _time(start) : null,
                      icon: const Icon(Icons.schedule),
                      label: Text(
                        (start
                                ? t('من ', 'משעה ', 'From ')
                                : t('حتى ', 'עד ', 'Until ')) +
                            ((start ? from : to) ?? '—'),
                      ),
                    ),
                  TextButton(
                    onPressed: editable && (from != null || to != null)
                        ? () => _change(() {
                            from = null;
                            to = null;
                          })
                        : null,
                    child: Text(
                      t(
                        'نفس ساعات الموقع',
                        'לפי שעות האתר',
                        'Use website hours',
                      ),
                    ),
                  ),
                ],
              ),
              if (invalidTime)
                Text(
                  t(
                    'اختر وقت بداية ونهاية مختلفين.',
                    'בחרו זמני התחלה וסיום שונים.',
                    'Choose different start and end times.',
                  ),
                  style: TextStyle(color: colors.error),
                ),
              if (from != null && to != null && from!.compareTo(to!) > 0)
                Text(
                  t(
                    'يمتد التوصيل إلى اليوم التالي ضمن ساعات الموقع.',
                    'המשלוח נמשך למחרת בשעות האתר.',
                    'Continues into the next day during website hours.',
                  ),
                ),
            ],
            const Divider(),
            Text(
              t('مناطق التوصيل', 'אזורי משלוח', 'Delivery zones'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final z in zones) _zoneRow(z),
            if (owner)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  key: const Key('add-zone'),
                  onPressed: editable && zones.length < 60
                      ? () => _zone()
                      : null,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: Text(t('إضافة منطقة', 'הוספת אזור', 'Add zone')),
                ),
              ),
            if (needsZone)
              Text(
                t(
                  'أضف منطقة مفعّلة واحدة على الأقل.',
                  'נדרש לפחות אזור פעיל אחד.',
                  'Add at least one active zone.',
                ),
                style: TextStyle(color: colors.error),
              ),
            if (owner && needsConfirmation)
              CheckboxListTile(
                key: const Key('devices-confirmed'),
                contentPadding: EdgeInsets.zero,
                value: confirmed,
                onChanged: editable
                    ? (v) => setState(() {
                        confirmed = v ?? false;
                      })
                    : null,
                title: Text(
                  t(
                    'حدّثت أجهزة الكاشير والمطبخ إلى نسخة تدعم التوصيل.',
                    'עדכנתי את כל הקופות ומסכי המטבח לגרסה התומכת במשלוח.',
                    'All tills and kitchen screens have been updated to support delivery.',
                  ),
                ),
              ),
          ],
          if (error != null)
            Text(error!, style: TextStyle(color: colors.error)),
          Wrap(
            spacing: 8,
            children: [
              if (owner)
                FilledButton.icon(
                  key: const Key('save-delivery'),
                  onPressed: ready ? () => _load(save: true) : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    t(
                      'حفظ إعدادات التوصيل',
                      'שמירת הגדרות משלוח',
                      'Save delivery settings',
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        if (!dirty ||
                            await _confirm(
                              t(
                                'تجاهل التغييرات غير المحفوظة؟',
                                'למחוק שינויים שלא נשמרו?',
                                'Discard unsaved changes?',
                              ),
                              reload,
                            )) {
                          if (mounted) await _load();
                        }
                      },
                icon: const Icon(Icons.refresh),
                label: Text(reload),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _zoneRow(_Json z) {
    final name = z['name'] as String;
    final fee = _money(z['fee_minor'] as int),
        minimum = _money(z['minimum_minor'] as int),
        mins = z['transit_minutes'];
    final free = z['free_from_minor'] as int?;
    final remove = t('حذف', 'מחיקה', 'Remove');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      enabled: z['enabled'] == true || editable,
      leading: Switch.adaptive(
        value: z['enabled'] as bool,
        onChanged: editable
            ? (v) => _change(() {
                z['enabled'] = v;
              })
            : null,
      ),
      subtitle: Text(
        [
          t('أجرة $fee شيكل', 'דמי משלוח ₪$fee', 'Fee ₪$fee'),
          t('حد أدنى $minimum شيكل', 'מינימום ₪$minimum', 'Minimum ₪$minimum'),
          t('$mins دقيقة', '$mins דקות', '$mins min'),
          if (free != null)
            t(
              'مجاني من ${_money(free)} شيكل',
              'חינם מ־₪${_money(free)}',
              'Free from ₪${_money(free)}',
            ),
        ].join(' · '),
      ),
      onTap: editable ? () => _zone(z) : null,
      trailing: owner
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: editable ? () => _zone(z) : null,
                  tooltip: t('تعديل', 'עריכה', 'Edit'),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  onPressed: editable
                      ? () async {
                          if (await _confirm(
                                t(
                                  'حذف منطقة $name؟',
                                  'למחוק את $name?',
                                  'Remove $name?',
                                ),
                                remove,
                              ) &&
                              mounted &&
                              editable)
                            _change(() {
                              zones.remove(z);
                            });
                        }
                      : null,
                  tooltip: remove,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            )
          : null,
    );
  }
}

class _ZoneEditor extends StatefulWidget {
  const _ZoneEditor({
    required this.t,
    required this.zone,
    required this.existing,
  });
  final _Translate t;
  final _Json? zone;
  final Set<String> existing;
  @override
  State<_ZoneEditor> createState() => _ZoneEditorState();
}

class _ZoneEditorState extends State<_ZoneEditor> {
  final form = GlobalKey<FormState>();
  late final fields = <String, String>{
    'name': widget.zone?['name'] as String? ?? '',
    for (final k in ['fee_minor', 'minimum_minor', 'free_from_minor'])
      k: widget.zone?[k] != null
          ? _moneyInput(widget.zone![k] as int)
          : (k == 'minimum_minor' ? '0' : ''),
    'transit_minutes': (widget.zone?['transit_minutes'] ?? 20).toString(),
  };
  void _apply() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'id': widget.zone?['id'] ?? newOnlineOrderMutationId(),
      'enabled': widget.zone?['enabled'] ?? true,
      'name': fields['name']!.trim(),
      for (final k in ['fee_minor', 'minimum_minor', 'free_from_minor'])
        k: deliveryMinor(fields[k]!),
      'transit_minutes': int.parse(_digits(fields['transit_minutes']!)),
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final labels = {
      'name': t(
        'اسم المنطقة كما يظهر للزبون',
        'שם האזור שיוצג ללקוח',
        'Zone name shown to customers',
      ),
      'fee_minor': t('أجرة التوصيل بالشيكل', 'דמי משלוח ₪', 'Delivery fee ₪'),
      'minimum_minor': t(
        'الحد الأدنى للأصناف بالشيكل',
        'מינימום פריטים ₪',
        'Minimum food subtotal ₪',
      ),
      'free_from_minor': t(
        'مجاني من مبلغ بالشيكل (اختياري)',
        'חינם מסכום ₪ (רשות)',
        'Free from ₪ (optional)',
      ),
      'transit_minutes': t(
        'دقائق الطريق بعد التحضير',
        'זמן נסיעה בדקות לאחר ההכנה',
        'Travel minutes after preparation',
      ),
    };
    return AlertDialog(
      title: Text(t('منطقة التوصيل', 'אזור משלוח', 'Delivery zone')),
      scrollable: true,
      content: SizedBox(
        width: 410,
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in labels.entries)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: TextFormField(
                    key: Key('zone-${entry.key}'),
                    initialValue: fields[entry.key],
                    keyboardType: entry.key == 'name'
                        ? TextInputType.text
                        : TextInputType.numberWithOptions(
                            decimal: entry.key != 'transit_minutes',
                          ),
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: entry.value,
                      errorMaxLines: 3,
                    ),
                    onChanged: (v) => fields[entry.key] = v,
                    validator: (v) {
                      final text = v?.trim() ?? '';
                      if (entry.key == 'name') {
                        if (text.isEmpty ||
                            text.runes.length > 60 ||
                            RegExp(
                              r'[\u202a-\u202e\u2066-\u2069]',
                            ).hasMatch(text) ||
                            widget.existing.contains(_normalize(text)))
                          return t(
                            'أدخل اسمًا مميزًا حتى 60 حرفًا.',
                            'שם ייחודי עד 60 תווים.',
                            'Enter a unique name up to 60 characters.',
                          );
                      } else if (entry.key == 'transit_minutes') {
                        final minutes = int.tryParse(_digits(text));
                        if (minutes == null || minutes < 1 || minutes > 240)
                          return t(
                            'من 1 إلى 240 دقيقة',
                            'בין 1 ל־240 דקות',
                            'Enter 1–240 minutes',
                          );
                      } else {
                        final amount = deliveryMinor(text);
                        if (entry.key == 'free_from_minor' && text.isEmpty)
                          return null;
                        if (amount == null)
                          return t(
                            'أدخل مبلغًا من 0 إلى 100000 بمنزلتين كحد أقصى.',
                            'הזינו סכום בין 0 ל־100000 עם עד שתי ספרות עשרוניות.',
                            'Enter 0–100000 with up to two decimal places.',
                          );
                        if (entry.key == 'free_from_minor' &&
                            amount <
                                (deliveryMinor(fields['minimum_minor']!) ?? 0))
                          return t(
                            'المبلغ أقل من الحد الأدنى.',
                            'הסכום נמוך מהמינימום.',
                            'Below minimum order.',
                          );
                      }
                      return null;
                    },
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                t(
                  'يُحسب الحد الأدنى والتوصيل المجاني على قيمة الأصناف دون الأجرة.',
                  'מינימום ומשלוח חינם מחושבים לפי הפריטים ללא דמי משלוח.',
                  'Minimum and free delivery use the items subtotal before the fee.',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('إلغاء', 'ביטול', 'Cancel')),
        ),
        FilledButton(
          key: const Key('apply-zone'),
          onPressed: _apply,
          child: Text(t('تطبيق', 'החלה', 'Apply')),
        ),
      ],
    );
  }
}

/// A snapshot of the saved settings for this branch. Pickup being enabled
/// alone is not evidence that checkout is open. Only the delivery window
/// has an explicit server verdict about availability at this instant.
class BranchServiceSummary extends StatefulWidget {
  const BranchServiceSummary({
    required this.repository,
    required this.branch,
    super.key,
  });
  final SupabaseOnlineOrderSettingsRepository repository;
  final String branch;
  @override
  State<BranchServiceSummary> createState() => _BranchServiceSummaryState();
}

class _BranchServiceSummaryState extends State<BranchServiceSummary> {
  late Future<_Json> _read = widget.repository.deliverySettings();

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    String t(String ar, String he, String en) => switch (lang) {
      'ar' => ar,
      'he' => he,
      _ => en,
    };
    return FutureBuilder<_Json>(
      future: _read,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const LinearProgressIndicator();
        final data = snapshot.data;
        final ok =
            data != null && data['ok'] == true && data['selected'] is bool;
        final linked = ok && data['selected'] == true;
        final published = linked && data['published'] == true;
        final summary = !ok
            ? t(
                'تعذّر قراءة حالة الموقع',
                'לא ניתן לקרוא את מצב האתר',
                'Could not read site status',
              )
            : !linked
            ? t(
                'الموقع غير مرتبط بهذا الفرع',
                'האתר לא מקושר לסניף זה',
                'Website not linked to this branch',
              )
            : published
            ? t('المنيو منشور', 'התפריט מפורסם', 'Menu published')
            : t('المنيو غير منشور', 'התפריט לא מפורסם', 'Menu not published');
        final detail = <String>[
          if (widget.branch.isNotEmpty) widget.branch,
          if (linked && data['pickup_enabled'] is bool)
            data['pickup_enabled'] == true
                ? t('الاستلام مفعّل', 'איסוף מופעל', 'Pickup enabled')
                : t('الاستلام معطّل', 'האיסוף כבוי', 'Pickup disabled'),
          if (linked && data['open_now'] is bool)
            published && data['open_now'] == true
                ? t(
                    'التوصيل متاح الآن',
                    'משלוחים זמינים כעת',
                    'Delivery available now',
                  )
                : t(
                    'التوصيل غير متاح الآن',
                    'משלוחים לא זמינים כעת',
                    'Delivery not available now',
                  ),
        ];
        final scheme = Theme.of(context).colorScheme;
        return Material(
          color: published ? const Color(0xffeaf7f0) : const Color(0xfff6f6f3),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 4, 10),
            child: Row(
              children: [
                Icon(
                  published ? Icons.language : Icons.info_outline,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail.join('   ·   '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('settings-service-refresh'),
                  tooltip: t('تحديث الحالة', 'רענון מצב', 'Refresh status'),
                  icon: const Icon(Icons.refresh),
                  onPressed: () => setState(
                    () => _read = widget.repository.deliverySettings(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
