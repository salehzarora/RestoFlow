import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show AdminSectionCard;
import 'cashier_shift_ring_repository.dart';
import 'online_order_settings_copy.dart';

class CashierShiftRingSection extends StatefulWidget {
  const CashierShiftRingSection({
    required this.repository,
    required this.branchName,
    super.key,
  });
  final CashierShiftRingRepository repository;
  final String? branchName;
  @override
  State<CashierShiftRingSection> createState() =>
      _CashierShiftRingSectionState();
}

class _CashierShiftRingSectionState extends State<CashierShiftRingSection> {
  final _code = TextEditingController();
  final _hours = TextEditingController();
  ShiftRingPolicy? _policy;
  List<RingFactor>? _factors;
  String? _factor;
  RingPolicyFailure? _error;
  bool _busy = false, _enabled = false, _codeRejected = false, _saved = false;
  int _epoch = 0;

  bool _current(int epoch) => mounted && _epoch == epoch;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CashierShiftRingSection old) {
    super.didUpdateWidget(old);
    if (!identical(widget.repository, old.repository)) {
      _epoch++;
      _code.clear();
      _hours.clear();
      _saved = false;
      _load();
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _hours.dispose();
    super.dispose();
  }

  void _accept(ShiftRingPolicy p) {
    _policy = p;
    _enabled = p.enabled;
    _factors = null;
    _error = null;
  }

  Future<void> _load() async {
    final repo = widget.repository, epoch = _epoch;
    setState(() {
      _busy = true;
      _error = null;
      _policy = null;
      _factors = null;
      _codeRejected = false;
    });
    try {
      if (!repo.currentOwner) throw RingPolicyFailure.unauthorized;
      if (!repo.auth.elevated) {
        final factors = await repo.auth.verifiedTotpFactors();
        if (!_current(epoch)) return;
        if (!repo.currentOwner) throw RingPolicyFailure.unauthorized;
        setState(() {
          _factors = factors;
          _factor = factors.firstOrNull?.id;
        });
      } else {
        final policy = await repo.read();
        if (_current(epoch)) setState(() => _accept(policy));
      }
    } catch (e) {
      if (_current(epoch))
        setState(
          () => _error = e is RingPolicyFailure
              ? e
              : RingPolicyFailure.unavailable,
        );
    } finally {
      if (_current(epoch)) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final repo = widget.repository,
        epoch = _epoch,
        owner = repo.owner,
        factor = _factor;
    final code = _code.text.trim();
    if (_busy ||
        owner == null ||
        factor == null ||
        !RegExp(r'^\d{6}$').hasMatch(code))
      return;
    setState(() {
      _busy = true;
      _codeRejected = false;
      _code.clear();
    });
    try {
      await repo.auth.verify(owner, factor, code);
      if (_current(epoch)) await _load();
    } catch (_) {
      if (_current(epoch))
        setState(() {
          _busy = false;
          _codeRejected = true;
        });
    }
  }

  Future<void> _save() async {
    final seen = _policy, epoch = _epoch, repo = widget.repository;
    if (_busy || seen == null || _enabled == seen.enabled) return;
    final hours = int.tryParse(_hours.text.trim());
    if (!seen.configured &&
        (hours == null || hours < 1 || hours > 2147483647 ~/ 60))
      return;
    setState(() {
      _busy = true;
      _saved = false;
    });
    try {
      await repo.save(seen, _enabled, seen.configured ? null : hours! * 60);
      if (!_current(epoch)) return;
      final fresh = await repo.read();
      if (_current(epoch))
        setState(() {
          _accept(fresh);
          _saved = true;
        });
    } catch (e) {
      if (_current(epoch))
        setState(() {
          // A timeout can follow a committed write. Only a fresh READ unlocks
          // editing; there is no automatic replay even across a branch change.
          _error = e is RingPolicyFailure ? e : RingPolicyFailure.unavailable;
          _policy = null;
        });
    } finally {
      if (_current(epoch)) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = OnlineOrderSettingsCopy.of(context),
        p = _policy,
        factors = _factors;
    final hours = int.tryParse(_hours.text.trim());
    return AdminSectionCard(
      key: const Key('cashier-shift-ring-section'),
      title: c.ringTitle,
      icon: Icons.notifications_active_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.branchName case final name? when name.isNotEmpty)
            Text(name, style: Theme.of(context).textTheme.titleSmall),
          Text(c.ringPurpose),
          if (_busy) const LinearProgressIndicator(),
          if (_error case final issue?) ...[
            Text(switch (issue) {
              RingPolicyFailure.unauthorized => c.denied,
              RingPolicyFailure.stale => c.conflict,
              RingPolicyFailure.invalid => c.invalid,
              RingPolicyFailure.unavailable => c.ringReadAgain,
            }),
            TextButton(onPressed: _busy ? null : _load, child: Text(c.reload)),
          ] else if (factors != null) ...[
            Text(factors.isEmpty ? c.ringNoFactor : c.ringVerify),
            if (factors.isNotEmpty) ...[
              if (factors.length > 1)
                DropdownButton<String>(
                  value: _factor,
                  items: [
                    for (final (i, factor) in factors.indexed)
                      DropdownMenuItem(
                        value: factor.id,
                        child: Text(factor.name ?? '${i + 1}'),
                      ),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _factor = v),
                ),
              TextField(
                key: const Key('ring-owner-code'),
                controller: _code,
                enabled: !_busy,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  labelText: c.ringCode,
                  errorText: _codeRejected ? c.ringInvalidCode : null,
                ),
                onChanged: (_) => setState(() => _codeRejected = false),
                onSubmitted: (_) => _verify(),
              ),
              TextButton(
                onPressed: (!_busy && _code.text.length == 6) ? _verify : null,
                child: Text(c.ringConfirm),
              ),
            ] else
              TextButton(
                onPressed: _busy ? null : _load,
                child: Text(c.reload),
              ),
          ] else if (p != null) ...[
            SwitchListTile(
              key: const Key('cashier-shift-ring-toggle'),
              contentPadding: EdgeInsets.zero,
              title: Text(c.ringDelegate),
              value: _enabled,
              onChanged: _busy || (p.configured && !p.policyEnabled)
                  ? null
                  : (v) => setState(() {
                      _enabled = v;
                      _saved = false;
                    }),
            ),
            if (p.configured && !p.policyEnabled) Text(c.ringPolicyOff),
            if (!p.configured && _enabled)
              TextField(
                key: const Key('cashier-shift-ring-hours'),
                controller: _hours,
                enabled: !_busy,
                decoration: InputDecoration(labelText: c.ringCapHours),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() => _saved = false),
              ),
            if (p.capMinutes case final minutes?)
              Text('${c.ringCapMinutes} $minutes'),
            FilledButton(
              key: const Key('cashier-shift-ring-save'),
              onPressed:
                  !_busy &&
                      _enabled != p.enabled &&
                      (p.configured ||
                          (hours != null &&
                              hours > 0 &&
                              hours <= 2147483647 ~/ 60))
                  ? _save
                  : null,
              child: Text(c.save),
            ),
            if (_saved) Text(c.saved),
          ],
        ],
      ),
    );
  }
}
