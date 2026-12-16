import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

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
    required this.platformOwner,
    required this.launcher,
    required this.transport,
    super.key,
  });

  final String organizationId;
  final String restaurantId;
  final String? reason;
  final bool platformOwner;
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
  bool _activity = false;
  bool _observingInput = false;
  int _checkGeneration = 0;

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

  Future<PlatformSupportSession?> _ownerSession({
    bool opening = false,
    bool renew = false,
  }) async {
    final transport = _transport;
    if (!widget.platformOwner || transport == null) return null;
    try {
      // The transport already bounds start. Keep awaiting its id even if
      // the route closes, so a late opening can still be ended precisely.
      final raw = opening
          ? await transport.invoke('platform_owner_open', {
              'p_organization_id': widget.organizationId,
              'p_restaurant_id': widget.restaurantId,
            })
          : await transport
                .invoke('platform_owner_check', {
                  'p_support_session_id': _id,
                  'p_renew': renew,
                })
                .timeout(const Duration(seconds: 12));
      // Even for this operator, only settings may be unlocked separately.
      // Every other dashboard action keeps the support read-only boundary.
      if (raw is! Map ||
          raw['platform_owner'] != true ||
          raw['read_only'] != true ||
          raw['support_session_id'] is! String ||
          raw['reason'] is! String ||
          raw['server_ts'] is! String ||
          raw['expires_at'] is! String) {
        return null;
      }
      final session = PlatformSupportSession.fromJson(raw);
      final serverTime = DateTime.tryParse(raw['server_ts'] as String);
      if (session == null ||
          session.id.trim().isEmpty ||
          session.reason.trim().isEmpty ||
          session.organizationId != widget.organizationId ||
          session.restaurantId != widget.restaurantId ||
          serverTime == null ||
          !session.expiresAt.isAfter(serverTime)) {
        return null;
      }
      // Keep the validated opening id so even an incorrectly unlocked
      // visit can be released without touching a replacement session.
      if (opening) _id = session.id;
      if (raw['editing'] is! bool ||
          (_session == null && raw['editing'] != false)) {
        return null;
      }
      return session;
    } catch (_) {
      return null;
    }
  }

  Future<void> _open(SyncRpcTransport? transport) async {
    try {
      final PlatformSupportSession? opened;
      if (widget.platformOwner) {
        opened = await _ownerSession(opening: true);
      } else {
        final handoff = await widget.launcher.start(
          organizationId: widget.organizationId,
          restaurantId: widget.restaurantId,
          reason: widget.reason!,
        );
        _id = handoff.supportSessionId;
        if (_leaving) {
          _release();
          return;
        }
        if (transport == null || _id!.isEmpty) {
          _back(VisitFailure.unavailable);
          return;
        }
        opened = await _repository
            .exchange(handoff.handoffToken, requireReadOnly: true)
            .timeout(const Duration(seconds: 20));
      }
      if (_leaving) {
        // The operator left while the server was opening the visit.
        _release();
        return;
      }
      if (!_matches(opened)) {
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
          (widget.platformOwner &&
              session!.expiresAt.isBefore(opened!.expiresAt)) ||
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
      _armExpiry(session!);
      if (widget.platformOwner) {
        // Root dialogs are outside the dashboard subtree. Observe gestures
        // and key presses there too, without consuming or recording them.
        WidgetsBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
        HardwareKeyboard.instance.addHandler(_onKey);
        _observingInput = true;
      }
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

  Future<PlatformSupportSession?> _current({bool renew = false}) =>
      widget.platformOwner
      ? _ownerSession(renew: renew)
      : _repository
            .current(requireReadOnly: true)
            .timeout(const Duration(seconds: 12), onTimeout: () => null);

  void _armExpiry(PlatformSupportSession session) {
    _expiry?.cancel();
    _expiry = Timer(
      session.remaining(DateTime.now()),
      () => _back(VisitFailure.expired),
    );
  }

  void _onPointer(PointerEvent event) {
    if (!event.synthesized &&
        (event is PointerDownEvent ||
            event is PointerScrollEvent ||
            event is PointerPanZoomUpdateEvent ||
            (event is PointerMoveEvent && event.down))) {
      _recordActivity();
    }
  }

  bool _onKey(KeyEvent event) {
    if (!event.synthesized &&
        (event is KeyDownEvent || event is KeyRepeatEvent)) {
      _recordActivity();
    }
    return false;
  }

  bool get _inForeground =>
      !_hidden &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _recordActivity() {
    if (_leaving || !_inForeground || _session == null) return;
    _activity = true;
    // The minute check coalesces input. An operator returning near the idle
    // deadline must not have to wait for the next tick to renew.
    if (_session!.remaining(DateTime.now()) < const Duration(seconds: 90)) {
      unawaited(_revalidate());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_leaving) return;
    if (state != AppLifecycleState.resumed) _activity = false;
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _checkGeneration++;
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
    if (_leaving || (_checking && !resuming)) return;
    final generation = ++_checkGeneration;
    _checking = true;
    final renew =
        widget.platformOwner && _activity && _inForeground && !resuming;
    _activity = false;
    final current = await _current(renew: renew);
    if (_leaving || generation != _checkGeneration) return;
    _checking = false;
    final previous = _session!;
    if (!_matches(current) ||
        current!.expiresAt.isBefore(previous.expiresAt) ||
        (!widget.platformOwner && current.expiresAt != previous.expiresAt)) {
      _back(VisitFailure.interrupted);
      return;
    }
    if (current.expiresAt.isAfter(previous.expiresAt)) {
      setState(() => _session = current);
      _armExpiry(current);
    }
    if (!renew && _activity && _inForeground) {
      // Input may have arrived during a non-renewing check, including
      // the last periodic check before the idle deadline.
      _recordActivity();
    }
    if (resuming &&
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
    if (_observingInput) {
      WidgetsBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
      HardwareKeyboard.instance.removeHandler(_onKey);
      _observingInput = false;
    }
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
              // Offstage alone leaves focused fields and shortcuts active.
              // Keep drafts mounted but block input until the resumed visit
              // has been confirmed by the server.
              ExcludeFocus(
                excluding: _hidden,
                child: Offstage(
                  offstage: _hidden,
                  child: PlatformSupportDashboard(
                    key: ValueKey(session.id),
                    session: session,
                    platformOwner: widget.platformOwner,
                    ownerClient:
                        widget.platformOwner &&
                            _transport is SupabaseSyncRpcTransport
                        ? Supabase.instance.client
                        : null,
                    transport: _transport!,
                    currency: _currency!,
                    branches: _branches,
                    endLabel: label,
                    onEnd: () async => _back(),
                  ),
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
