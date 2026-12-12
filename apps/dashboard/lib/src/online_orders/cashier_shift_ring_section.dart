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
  bool _busy = false, _codeRejected = false, _saved = false;
  BranchRingMode _mode = BranchRingMode.temporary;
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
    _mode = p.mode;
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
    if (_busy || seen == null || _mode == seen.mode) return;
    final hours = int.tryParse(_hours.text.trim());
    final requireHours =
        _mode == BranchRingMode.shift && seen.capMinutes == null;
    if (requireHours &&
        (hours == null || hours < 1 || hours > 2147483647 ~/ 60))
      return;
    setState(() {
      _busy = true;
      _saved = false;
    });
    try {
      await repo.save(seen, _mode, requireHours ? hours! * 60 : null);
      if (!_current(epoch)) return;
      final fresh = await repo.read();
      if (_current(epoch) && fresh.mode != _mode) throw RingPolicyFailure.stale;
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
            RadioGroup<BranchRingMode>(
              groupValue: _mode,
              onChanged: (mode) {
                if (_busy || mode == null) return;
                setState(() {
                  _mode = mode;
                  _saved = false;
                });
              },
              child: Column(
                children: [
                  for (final mode in BranchRingMode.values)
                    RadioListTile<BranchRingMode>(
                      key: Key('cashier-ring-${mode.name}'),
                      contentPadding: EdgeInsets.zero,
                      value: mode,
                      enabled: !_busy,
                      selected: _mode == mode,
                      title: Text(switch (mode) {
                        BranchRingMode.temporary => c.ringTemporary,
                        BranchRingMode.shift => c.ringDelegate,
                        BranchRingMode.device => c.ringDevice,
                      }),
                      subtitle: Text(switch (mode) {
                        BranchRingMode.temporary => c.ringTemporaryHelp,
                        BranchRingMode.shift => c.ringShiftHelp,
                        BranchRingMode.device => c.ringDeviceHelp,
                      }),
                    ),
                ],
              ),
            ),
            if (_mode == BranchRingMode.shift && p.capMinutes == null)
              TextField(
                key: const Key('cashier-shift-ring-hours'),
                controller: _hours,
                enabled: !_busy,
                decoration: InputDecoration(labelText: c.ringCapHours),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() => _saved = false),
              ),
            if (_mode == BranchRingMode.shift && p.capMinutes != null)
              Text(c.ringCapMinutes(p.capMinutes!)),
            if (_mode != p.mode)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(c.ringChangeHint),
              ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('cashier-shift-ring-save'),
              onPressed:
                  !_busy &&
                      _mode != p.mode &&
                      (_mode != BranchRingMode.shift ||
                          p.capMinutes != null ||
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
