import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_printing/restoflow_printing.dart'
    show formatReceiptCustomerPhone;

import '../data/pos_contact.dart';
import '../format/pos_contact_copy.dart';
import '../state/pos_contact.dart';
import '../state/pos_customer_suggestions.dart';

export '../data/pos_contact.dart' show ContactNotice;
export '../state/pos_contact.dart' show posWhatsAppEnabledProvider;

class ContactPhoneButton extends ConsumerWidget {
  const ContactPhoneButton({
    super.key,
    required this.phone,
    this.customer,
    this.orderId,
    this.manualPickup = false,
    this.knownLocal = false,
    this.child,
  });
  final String phone;
  final String? customer, orderId;
  final bool manualPickup, knownLocal;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    onPressed: () => showPosContact(
      context,
      ref,
      phone: phone,
      customer: customer,
      orderId: orderId,
      manualPickup: manualPickup,
      knownLocal: knownLocal,
    ),
    icon: const Icon(Icons.chat_outlined, size: 19),
    style: TextButton.styleFrom(
      alignment: AlignmentDirectional.centerStart,
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
    label: child ?? Text(phone, textDirection: TextDirection.ltr),
  );
}

bool contactWhatsAppAvailable(WidgetRef ref) =>
    ref.watch(posWhatsAppEnabledProvider);
String contactWhatsAppLabel(BuildContext context, {bool confirm = false}) {
  final copy = AppLocalizations.of(context);
  return confirm ? copy.contactConfirm : copy.contactChat;
}

Future<void> showPosContact(
  BuildContext context,
  WidgetRef ref, {
  String? phone,
  String? customer,
  String? orderId,
  String? orderCode,
  ContactNotice notice = ContactNotice.general,
  bool manualPickup = false,
  bool knownLocal = false,
}) async {
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
  final scope = ref.read(posCustomerSuggestionsScopeProvider);
  FocusScope.of(context).unfocus();
  // Ignore display snapshots for existing orders. A new scoped read supplies
  // both phone and order code, even when another till accepted the order.
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (_) => _ContactSheet(
      scope: scope,
      request: (
        phone: orderId == null ? phone : null,
        customer: orderId == null ? customer : null,
        orderId: orderId,
        notice: notice,
        manualPickup: manualPickup,
        knownLocal: knownLocal,
      ),
    ),
  );
}

class _ContactSheet extends ConsumerStatefulWidget {
  const _ContactSheet({required this.request, required this.scope});
  final ContactRequest request;
  final String? scope;
  @override
  ConsumerState<_ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends ConsumerState<_ContactSheet> {
  ContactPreview? _preview;
  ContactNotice _draft = ContactNotice.general;
  bool _busy = true;
  String? _feedback;
  int _generation = 0;

  String? _selectedMessage(ContactPreview data) => switch (_draft) {
    ContactNotice.general => data.message,
    ContactNotice.ready => data.manualReady,
    ContactNotice.dispatched => data.manualDispatch,
  };

  Widget _choice(ContactNotice kind, String label) => ChoiceChip(
    key: Key('pos-contact-${kind.name}'),
    label: Text(label),
    selected: _draft == kind,
    onSelected: _busy
        ? null
        : (_) => setState(() {
            _draft = kind;
            _feedback = null;
          }),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  Future<void> _refresh({ContactAction? action}) async {
    if (action != null && _busy) return;
    final ticket = ++_generation;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    ContactPreview? fresh;
    try {
      fresh = await ref
          .read(posContactLoaderProvider)(widget.request)
          .timeout(const Duration(seconds: 18));
    } catch (_) {
      /* No transport details or phone numbers in diagnostic output. */
    }
    if (!mounted || ticket != _generation) return;
    if (ref.read(posCustomerSuggestionsScopeProvider) != widget.scope ||
        ModalRoute.of(context)?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      setState(() {
        _busy = false;
        _preview = null;
      });
      return;
    }
    final copy = AppLocalizations.of(context);
    if (action == null ||
        fresh == null ||
        fresh.phone == null ||
        !fresh.sameAs(_preview!)) {
      setState(() {
        _preview = fresh;
        _busy = false;
        _draft = ContactNotice.general;
        if (action != null && fresh != null) _feedback = copy.contactNewData;
      });
      return;
    }
    final phone = fresh.phone!;
    final message = _selectedMessage(fresh);
    if (action.isChat &&
        (!fresh.enabled ||
            message == null ||
            (widget.request.orderId != null && message.isEmpty))) {
      setState(() {
        _busy = false;
        _feedback = copy.contactBlocked;
      });
      return;
    }
    final result = await ref.read(posContactLauncherProvider)(
      action,
      phone,
      action.isChat ? message! : '',
    );
    if (!mounted || ticket != _generation) return;
    if (result && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _feedback = switch (action) {
          ContactAction.whatsApp => copy.contactNoApp,
          ContactAction.whatsAppBusiness => copy.contactNoBusiness,
          ContactAction.dial => copy.contactNoDial,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active =
        ref.watch(posCustomerSuggestionsScopeProvider) == widget.scope;
    // Keep the auto-disposed, PIN-bound reader alive only while visible.
    ref.watch(posContactLoaderProvider);
    final data = active ? _preview : null;
    final message = data == null ? null : _selectedMessage(data);
    return SafeArea(
      key: const Key('pos-contact-sheet'),
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    copy.contactTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                CloseButton(onPressed: () => Navigator.of(context).pop()),
              ],
            ),
            if (_busy) const LinearProgressIndicator(),
            if (!_busy && data == null) ...[
              Text(copy.contactBlocked),
              if (active)
                TextButton.icon(
                  onPressed: () => _refresh(),
                  icon: const Icon(Icons.refresh),
                  label: Text(copy.contactRetry),
                ),
            ],
            if (data != null && data.phone == null) Text(copy.contactNoPhone),
            if (data != null && data.phone != null) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.person_outline,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                title: Text(
                  [
                    if (data.customer.isNotEmpty) data.customer,
                    if (data.orderCode != null) '\u200e${data.orderCode}\u200e',
                  ].join('  ·  '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    formatReceiptCustomerPhone(data.phone!),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              if (data.enabled) ...[
                if (data.manualReady != null)
                  Wrap(
                    spacing: 8,
                    children: [
                      _choice(ContactNotice.general, copy.contactOrder),
                      _choice(ContactNotice.ready, copy.contactManualReady),
                      if (data.manualDispatch != null)
                        _choice(ContactNotice.dispatched, copy.contactDispatch),
                    ],
                  )
                else if (widget.request.notice != ContactNotice.general)
                  Text(
                    widget.request.notice == ContactNotice.ready
                        ? copy.contactManualReady
                        : copy.contactDispatch,
                    style: theme.textTheme.titleMedium,
                  ),
                if (_draft != ContactNotice.general)
                  Text(
                    _draft == ContactNotice.dispatched
                        ? copy.contactManualDispatchHint
                        : copy.contactManualHint,
                    style: theme.textTheme.bodySmall,
                  ),
                if (message != null && message.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      message,
                      key: const Key('pos-contact-message'),
                      textDirection: data.language == 'en'
                          ? TextDirection.ltr
                          : TextDirection.rtl,
                      style: theme.textTheme.titleMedium?.copyWith(height: 1.5),
                    ),
                  ),
                Text(copy.contactConsent, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                _WhatsAppButtons(
                  onSelect: _busy ? null : (action) => _refresh(action: action),
                ),
              ] else
                Text(copy.contactOff),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('pos-contact-dial'),
                      icon: const Icon(Icons.call_outlined),
                      label: Text(copy.contactCall),
                      onPressed: _busy
                          ? null
                          : () => _refresh(action: ContactAction.dial),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton.icon(
                      key: const Key('pos-contact-copy'),
                      icon: const Icon(Icons.copy_outlined),
                      label: Text(copy.contactCopy),
                      onPressed: _busy
                          ? null
                          : () async {
                              await Clipboard.setData(
                                ClipboardData(
                                  text: formatReceiptCustomerPhone(data.phone!),
                                ),
                              );
                              if (mounted)
                                setState(() => _feedback = copy.contactCopied);
                            },
                    ),
                  ),
                ],
              ),
              if (_feedback != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _feedback!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WhatsAppButtons extends StatelessWidget {
  const _WhatsAppButtons({required this.onSelect});

  final ValueChanged<ContactAction>? onSelect;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    // Two large targets on tablets, stacked on narrow screens or larger text.
    final minWidth = MediaQuery.textScalerOf(context).scale(14) * 15;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final half = (constraints.maxWidth - gap) / 2;
        final width = half >= minWidth ? half : constraints.maxWidth;
        Widget chat(ContactAction action) {
          final business = action == ContactAction.whatsAppBusiness;
          return SizedBox(
            width: width,
            child: FilledButton.icon(
              key: Key(
                business
                    ? 'pos-contact-whatsapp-business'
                    : 'pos-contact-whatsapp',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: business
                    ? const Color(0xff075c60)
                    : const Color(0xff08754c),
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              onPressed: onSelect == null ? null : () => onSelect!(action),
              icon: Icon(
                business ? Icons.business_center_outlined : Icons.chat_outlined,
              ),
              label: Text(
                business ? copy.contactBusiness : copy.contactRegular,
              ),
            ),
          );
        }

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            chat(ContactAction.whatsApp),
            chat(ContactAction.whatsAppBusiness),
          ],
        );
      },
    );
  }
}
