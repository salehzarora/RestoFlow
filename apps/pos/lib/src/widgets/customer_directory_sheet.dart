import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_domain/restoflow_domain.dart' show OrderType;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/customer_phone.dart';
import '../data/order_submission.dart' show kCustomerNameMaxLength;
import '../data/pos_customer_directory.dart';
import '../format/money_format.dart';
import '../format/pos_numbers.dart';
import '../state/pos_customer_directory_provider.dart';
import '../state/pos_customer_suggestions.dart';
import 'order_status_pills.dart' show orderStatusLabelFor;
import 'pos_contact.dart';

/// Contact and order data live only inside this route's current device/PIN scope.
class CustomerDirectorySheet extends ConsumerWidget {
  const CustomerDirectorySheet({super.key});

  static Future<void> show(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const CustomerDirectorySheet(),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(posCustomerSuggestionsScopeProvider);
    final directory = ref.watch(posCustomerDirectoryRepositoryProvider);
    final l10n = AppLocalizations.of(context);
    if (scope == null || directory == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.posCustomerDirectoryTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.posCustomerDirectoryUnavailable,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return _DirectoryView(key: ObjectKey(scope), directory: directory);
  }
}

class _DirectoryView extends StatefulWidget {
  const _DirectoryView({super.key, required this.directory});
  final PosCustomerDirectoryRepository directory;

  @override
  State<_DirectoryView> createState() => _DirectoryViewState();
}

class _DirectoryViewState extends State<_DirectoryView> {
  final _search = TextEditingController();
  String _query = '';
  int _listRevision = 0;
  int _historyRevision = 0;
  PosDirectoryCustomer? _customer;
  bool _editing = false;
  bool _denied = false;

  void _denyAccess() {
    FocusManager.instance.primaryFocus?.unfocus();
    _search.clear();
    setState(() {
      _denied = true;
      _query = '';
      _customer = null;
      _editing = false;
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _back() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (_editing) {
        _editing = false;
      } else {
        _customer = null;
        _listRevision++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_denied) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.posCustomerDirectoryTitle)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.posCustomerDirectoryUnavailable,
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () => setState(() => _denied = false),
                child: Text(l10n.posSyncRetry),
              ),
            ],
          ),
        ),
      );
    }
    final customer = _customer;
    final title = _editing
        ? l10n.posCustomerDirectoryEdit
        : (customer?.name ?? l10n.posCustomerDirectoryTitle);
    return PopScope(
      canPop: customer == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && customer != null) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: customer == null ? null : BackButton(onPressed: _back),
          actions: [
            if (!_editing) ...[
              if (customer != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.posCustomerDirectoryEdit,
                  onPressed: () => setState(() => _editing = true),
                ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: l10n.ordersRefresh,
                onPressed: () => setState(() {
                  if (customer == null) {
                    _listRevision++;
                  } else {
                    _historyRevision++;
                  }
                }),
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: _editing && customer != null
                  ? _EditCustomer(
                      customer: customer,
                      directory: widget.directory,
                      onDenied: _denyAccess,
                      reloadList: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() {
                          _editing = false;
                          _customer = null;
                          _listRevision++;
                        });
                      },
                    )
                  : customer == null
                  ? Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: TextField(
                            controller: _search,
                            textInputAction: TextInputAction.search,
                            maxLength: kCustomerNameMaxLength,
                            onChanged: (value) => setState(() {
                              final query = value.trim();
                              if (query != _query) _listRevision++;
                              _query = query;
                            }),
                            decoration: InputDecoration(
                              labelText: l10n.posCustomerDirectorySearch,
                              prefixIcon: const Icon(Icons.search),
                              counterText: '',
                              suffixIcon: _search.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: MaterialLocalizations.of(
                                        context,
                                      ).deleteButtonTooltip,
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _search.clear();
                                        setState(() {
                                          _query = '';
                                          _listRevision++;
                                        });
                                      },
                                    ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _PagedList<PosDirectoryCustomer>(
                            key: ValueKey(_listRevision),
                            empty: l10n.posCustomerDirectoryEmpty,
                            onDenied: _denyAccess,
                            debounce: _query.isNotEmpty,
                            rowId: (row) => row.id,
                            load: (cursor) =>
                                widget.directory.search(_query, cursor: cursor),
                            row: (context, row) => ListTile(
                              key: ValueKey(row.id),
                              leading: const Icon(Icons.person_outline),
                              title: Text(row.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (row.phone case final phone?)
                                    ContactPhoneButton(
                                      phone: phone,
                                      customer: row.name,
                                    ),
                                  if (row.lastOrderAt case final last?)
                                    Text(
                                      l10n.posCustomerDirectoryLastOrder(
                                        _displayDate(context, last),
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Text(
                                posCountsLabel(
                                  l10n.posCustomerDirectoryCount(
                                    row.orderCount,
                                  ),
                                ),
                              ),
                              onTap: () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                setState(() {
                                  _customer = row;
                                  _historyRevision = 0;
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (customer.phone case final phone?)
                                ContactPhoneButton(
                                  phone: phone,
                                  customer: customer.name,
                                ),
                              Text(
                                l10n.posCustomerDirectoryOrderHistory,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _PagedList<CustomerHistoryOrder>(
                            key: ValueKey((customer.id, _historyRevision)),
                            empty: l10n.posCustomerDirectoryNoOrders,
                            onDenied: _denyAccess,
                            rowId: (order) => order.id,
                            load: (cursor) => widget.directory.history(
                              customer.id,
                              cursor: cursor,
                            ),
                            row: (_, order) => _HistoryOrderTile(
                              key: ValueKey(order.id),
                              order: order,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

String _displayDate(BuildContext context, DateTime date) {
  final local = date.toLocal();
  final ml = MaterialLocalizations.of(context);
  return '${ml.formatCompactDate(local)} · ${ml.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
}

bool _deniedByServer(Exception error) =>
    error is SyncTransportException &&
    (error.kind == SyncTransportErrorKind.auth || error.code == '42501');

class _HistoryOrderTile extends StatelessWidget {
  const _HistoryOrderTile({super.key, required this.order});
  final CustomerHistoryOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = switch (order.type) {
      'takeaway' => OrderType.takeaway,
      'dine_in' => OrderType.dineIn,
      _ => null,
    };
    return ExpansionTile(
      title: Text(order.code),
      subtitle: Text(
        '${_displayDate(context, order.date)}\n${orderStatusLabelFor(l10n, order.status, type)} · ${MoneyFormatter.formatMinor(order.totalMinor, order.currency)}',
      ),
      children: [
        for (final line in order.items)
          ListTile(
            dense: true,
            leading: Text(
              posCountsLabel(l10n.posCustomerDirectoryQuantity(line.quantity)),
            ),
            title: Text(
              line.name.trim().isEmpty
                  ? l10n.posCustomerDirectoryUnnamedItem
                  : line.name,
            ),
            subtitle: line.modifiers.isEmpty && (line.note?.isEmpty ?? true)
                ? null
                : Text(
                    [
                      for (final m in line.modifiers)
                        '${m.name.trim().isEmpty ? l10n.posCustomerDirectoryUnnamedOption : m.name} ${posCountsLabel(l10n.posCustomerDirectoryQuantity(m.quantity))}',
                      if (line.note case final note? when note.isNotEmpty) note,
                    ].join('\n'),
                  ),
          ),
      ],
    );
  }
}

class _PagedList<T> extends StatefulWidget {
  const _PagedList({
    super.key,
    required this.load,
    required this.row,
    required this.rowId,
    required this.empty,
    required this.onDenied,
    this.debounce = false,
  });
  final Future<CustomerDirectoryPage<T>> Function(CustomerDirectoryCursor?)
  load;
  final Widget Function(BuildContext, T) row;
  final String Function(T) rowId;
  final String empty;
  final VoidCallback onDenied;
  final bool debounce;
  @override
  State<_PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<_PagedList<T>> {
  final _rows = <T>[];
  final _ids = <String>{};
  CustomerDirectoryCursor? _cursor;
  Timer? _timer;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.debounce) {
      _timer = Timer(const Duration(milliseconds: 250), _load);
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final page = await widget.load(_cursor);
      if (!mounted) return;
      setState(() {
        _rows.addAll(page.rows.where((row) => _ids.add(widget.rowId(row))));
        _cursor = page.nextCursor;
        _loading = false;
        _failed = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      if (_deniedByServer(error)) {
        widget.onDenied();
        return;
      }
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _request() {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _rows.length + 1,
      itemBuilder: (context, index) {
        if (index < _rows.length) return widget.row(context, _rows[index]);
        if (_loading)
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        if (_failed)
          return Column(
            children: [
              Text(l10n.posCustomerDirectoryLoadError),
              TextButton(onPressed: _request, child: Text(l10n.posSyncRetry)),
            ],
          );
        if (_rows.isEmpty)
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(widget.empty, textAlign: TextAlign.center),
          );
        if (_cursor != null)
          return Center(
            child: TextButton(
              onPressed: _request,
              child: Text(l10n.ordersLoadMore),
            ),
          );
        return const SizedBox.shrink();
      },
    );
  }
}

class _EditCustomer extends StatefulWidget {
  const _EditCustomer({
    required this.customer,
    required this.directory,
    required this.onDenied,
    required this.reloadList,
  });
  final PosDirectoryCustomer customer;
  final PosCustomerDirectoryRepository directory;
  final VoidCallback reloadList;
  final VoidCallback onDenied;
  @override
  State<_EditCustomer> createState() => _EditCustomerState();
}

class _EditCustomerState extends State<_EditCustomer> {
  late final _name = TextEditingController(text: widget.customer.name);
  late final _phone = TextEditingController(text: widget.customer.phone);
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  bool _failed = false;
  bool _conflict = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.directory.update(
        widget.customer,
        _name.text.trim(),
        normalizeCustomerPhone(_phone.text),
      );
      if (mounted) widget.reloadList();
    } on Exception catch (error) {
      if (!mounted) return;
      if (_deniedByServer(error)) {
        widget.onDenied();
        return;
      }
      setState(() {
        _saving = false;
        _failed = true;
        _conflict =
            error is SyncTransportException &&
            (error.code == '40001' || error.code == '23505');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            enabled: !_saving,
            textInputAction: TextInputAction.next,
            maxLength: kCustomerNameMaxLength,
            decoration: InputDecoration(labelText: l10n.customerNameLabel),
            validator: (s) => (s?.trim().isEmpty ?? true)
                ? l10n.posCustomerDirectoryNameRequired
                : null,
          ),
          TextFormField(
            controller: _phone,
            enabled: !_saving,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            maxLength: kCustomerPhoneMaxLength,
            decoration: InputDecoration(
              labelText: l10n.customerPhoneLabel,
              hintText: l10n.customerPhonePlaceholder,
            ),
            validator: (s) => validateCustomerPhone(s).isAcceptable
                ? null
                : l10n.customerPhoneErrorInvalid,
            onFieldSubmitted: (_) => _submit(),
          ),
          if (_failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                _conflict
                    ? l10n.posCustomerDirectoryEditConflict
                    : l10n.posCustomerDirectorySaveError,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.adminSave),
                ),
                if (_failed)
                  TextButton(
                    onPressed: widget.reloadList,
                    child: Text(l10n.ordersRefresh),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
