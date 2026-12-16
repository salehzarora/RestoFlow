import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import '../data/platform_admin_repository.dart';
import '../data/support_access.dart';
import '../state/platform_admin_providers.dart';
import 'hub_widgets.dart';

enum VisitFailure { unavailable, refused, expired, interrupted }

/// A private route in the signed-in admin app. No navigation to another
/// origin, new authentication client, restoration data or URL parameters.
class SupportVisitPage extends ConsumerStatefulWidget {
  const SupportVisitPage({
    required this.organizationId,
    required this.restaurantId,
    required this.reason,
    required this.launcher,
    required this.transport,
    super.key,
  });

  final String organizationId;
  final String restaurantId;
  final String reason;
  final PlatformSupportLauncher launcher;
  final SyncRpcTransport? transport;

  @override
  ConsumerState<SupportVisitPage> createState() => _SupportVisitPageState();
}

class _SupportVisitPageState extends ConsumerState<SupportVisitPage>
    with WidgetsBindingObserver {
  late final _transport = widget.transport;
  late final _repository = PlatformSupportRepository(_transport);
  String? _id;
  PlatformSupportSession? _session;
  Map<String, String> _branches = const {};
  String? _currency;
  Timer? _check;
  Timer? _expiry;
  bool _leaving = false;
  bool _checking = false;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Capture the transport before any await, even on a very early back.
    final transport = _transport;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_leaving) unawaited(_open(transport));
    });
  }

  bool _matches(PlatformSupportSession? value) =>
      value != null &&
      value.id == _id &&
      value.organizationId == widget.organizationId &&
      value.restaurantId == widget.restaurantId &&
      value.expiresAt.isAfter(DateTime.now());

  Future<void> _open(SyncRpcTransport? transport) async {
    try {
      final handoff = await widget.launcher.start(
        organizationId: widget.organizationId,
        restaurantId: widget.restaurantId,
        reason: widget.reason,
      );
      _id = handoff.supportSessionId;
      if (_leaving) {
        // Back was pressed before the server returned the new id.
        _release();
        return;
      }
      if (transport == null || _id!.isEmpty) {
        _back(VisitFailure.unavailable);
        return;
      }
      final exchanged = await _repository
          .exchange(handoff.handoffToken, requireReadOnly: true)
          .timeout(const Duration(seconds: 20));
      if (_leaving) return;
      if (!_matches(exchanged)) {
        _back(VisitFailure.refused);
        return;
      }
      // Support itself cannot enumerate an organization. Project only the
      // selected restaurant's active branches from the gated admin snapshot.
      final hub = await ref
          .read(hubProvider.future)
          .timeout(const Duration(seconds: 20));
      if (_leaving) return;
      final restaurant = hub.restaurants.singleWhere(
        (r) => r.id == widget.restaurantId && r.orgId == widget.organizationId,
      );
      final branches = {
        for (final b in restaurant.branches)
          if (b.status == 'active' && b.id.isNotEmpty) b.id: b.name,
      };
      final session = await _current();
      if (_leaving) return;
      if (!_matches(session) ||
          !restaurant.active ||
          branches.isEmpty ||
          restaurant.currency.isEmpty) {
        _back(VisitFailure.refused);
        return;
      }
      setState(() {
        _session = session;
        _branches = Map.unmodifiable(branches);
        _currency = restaurant.currency;
      });
      _expiry = Timer(
        session!.remaining(DateTime.now()),
        () => _back(VisitFailure.expired),
      );
      _check = Timer.periodic(const Duration(minutes: 1), (_) {
        if (!_hidden) unawaited(_revalidate());
      });
    } on PlatformAdminException catch (error) {
      _back(
        error.kind == PlatformAdminErrorKind.notConfigured
            ? VisitFailure.unavailable
            : VisitFailure.refused,
      );
    } catch (_) {
      _back(VisitFailure.refused);
    }
  }

  Future<PlatformSupportSession?> _current() => _repository
      .current(requireReadOnly: true)
      .timeout(const Duration(seconds: 12), onTimeout: () => null);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_leaving) return;
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      final route = ModalRoute.of(context);
      if (route != null && route.isActive && !route.isCurrent) {
        Navigator.of(
          context,
        ).popUntil((candidate) => candidate == route || candidate.isFirst);
      }
      setState(() => _hidden = true);
    } else if (state == AppLifecycleState.resumed && _hidden) {
      if (_session == null) {
        setState(() => _hidden = false);
      } else {
        unawaited(_revalidate(resuming: true));
      }
    }
  }

  Future<void> _revalidate({bool resuming = false}) async {
    if (_checking && !resuming) return;
    _checking = true;
    final current = await _current();
    _checking = false;
    if (_leaving) return;
    if (!_matches(current) || current!.expiresAt != _session!.expiresAt) {
      _back(VisitFailure.interrupted);
    } else if (resuming &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      setState(() => _hidden = false);
    }
  }

  void _back([VisitFailure? failure]) {
    if (_leaving || !mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    final navigator = Navigator.of(context);
    _release();
    // Flutter dialogs may use the root navigator. Dismiss anything opened
    // over this visit before removing the dashboard (also on revocation).
    navigator.popUntil((candidate) => candidate == route || candidate.isFirst);
    if (route.isCurrent) navigator.pop(failure);
  }

  void _release() {
    _leaving = true;
    _check?.cancel();
    _expiry?.cancel();
    final id = _id;
    _id = null;
    if (id != null && id.isNotEmpty) unawaited(_end(id));
  }

  Future<void> _end(String id) async {
    // An old tab must never end another visit started later by this admin.
    try {
      await _transport?.invoke('platform_support_end', {
        'p_support_session_id': id,
      });
    } catch (_) {
      // On disconnect the server's own TTL remains the backstop.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = context.tr(
      'رجوع للأدمن',
      'חזרה לניהול המערכת',
      'Back to admin',
    );
    final session = _session;
    return PopScope<VisitFailure>(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _release();
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (session != null)
              Offstage(
                offstage: _hidden,
                child: PlatformSupportDashboard(
                  key: ValueKey(session.id),
                  session: session,
                  transport: _transport!,
                  currency: _currency!,
                  branches: _branches,
                  endLabel: label,
                  onEnd: () async => _back(),
                ),
              ),
            if (session == null || _hidden)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    gap,
                    TextButton.icon(
                      key: const Key('support-cancel-opening'),
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back),
                      label: Text(label),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
