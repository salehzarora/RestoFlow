/// POS-OPERATIONS-SYNC-001 — the client seam over `public.pos_order_snapshots`.
///
/// This is the POS's FIRST authoritative order read. Before it, the device
/// recorded what it submitted and never heard from the server again.
library;

import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import 'order_snapshot.dart';

/// One page of authoritative snapshots.
class PosSnapshotPage {
  const PosSnapshotPage({
    required this.orders,
    required this.hasMore,
    this.nextCursor,
  });

  static const PosSnapshotPage empty = PosSnapshotPage(
    orders: <PosOrderSnapshot>[],
    hasMore: false,
  );

  final List<PosOrderSnapshot> orders;

  /// True when the page filled its limit and more may lie behind it.
  ///
  /// A bounded page is NOT a deletion: an order missing from this page has not
  /// been deleted, it simply is not on this page. Nothing may infer removal here.
  final bool hasMore;

  /// Where to resume. Null at the end of the feed.
  final PosSyncCursor? nextCursor;
}

enum PosOrderBoardSection { open, closed }

class PosOrderBoardRow {
  const PosOrderBoardRow(this.cursor, this.revision, {this.customerName});
  final PosSyncCursor cursor;
  final int revision;
  final String? customerName;
}

class PosOrderBoardPage {
  const PosOrderBoardPage(this.rows, {required this.hasMore});

  final List<PosOrderBoardRow> rows;
  final bool hasMore;
}

abstract interface class PosOrderBoardRepository
    implements OrderSnapshotRepository {
  Future<PosOrderBoardPage> fetchBoardPage(
    PosOrderBoardSection section, {
    PosSyncCursor? before,
    int limit = 100,
  });
}

/// Why a pull failed. The distinction is load-bearing: a TRANSPORT failure is
/// retryable and must NOT clear the rows already on screen; a REFUSED session is
/// not retryable by the same means; a MALFORMED page must never advance the cursor.
enum PosSnapshotFailure { transport, session, malformed }

class PosSnapshotException implements Exception {
  const PosSnapshotException(this.failure, [this.message]);

  final PosSnapshotFailure failure;
  final String? message;

  bool get isRetryable => failure == PosSnapshotFailure.transport;

  @override
  String toString() => 'PosSnapshotException(${failure.name})';
}

/// Reads authoritative order snapshots for THIS device's branch.
abstract class OrderSnapshotRepository {
  /// INCREMENTAL — "what has CHANGED since I last looked?"
  ///
  /// ASCENDING (sync_at, id), strictly AFTER [cursor]. This drives the DURABLE
  /// change-feed cursor, which only ever moves forward.
  ///
  /// [cursor] must NOT be null in normal operation: a cursorless call is the WINDOW
  /// question, and the two are different. See [fetchWindow].
  Future<PosSnapshotPage> fetchChanges({
    PosSyncCursor? cursor,
    int limit = 50,
    int windowDays = 2,
  });

  /// WINDOW — "show me the branch, NEWEST FIRST."
  ///
  /// DESCENDING (sync_at, id), strictly BEFORE [before]; a null [before] starts at
  /// the newest order on the branch.
  ///
  /// NEWEST-FIRST IS A CORRECTNESS REQUIREMENT, NOT A PREFERENCE. This used to be
  /// served by an ASCENDING page from the start of the window, so the first page
  /// returned the OLDEST rows: on a busy branch the cashier saw yesterday's breakfast
  /// while the order placed ninety seconds ago sat thousands of rows away — and a
  /// client that gave up after N pages would never reach it, while still reporting a
  /// successful sync. Descending makes the newest order the first row of the first
  /// page, by construction, at any volume.
  Future<PosSnapshotPage> fetchWindow({
    PosSyncCursor? before,
    int limit = 50,
    int windowDays = 2,
  });

  /// TARGETED: authoritative snapshots for specific orders, ignoring the window.
  /// Used after a write, a conflict, or a typed refusal, so the device learns the
  /// truth about exactly the order it just touched.
  Future<PosSnapshotPage> fetchOrders(List<String> orderIds);
}

/// REAL repository — `public.pos_order_snapshots` over the same anon-key +
/// PIN/device-session transport as every other POS RPC. Never the `app` schema,
/// never a service-role key (D-011).
///
/// FAIL CLOSED: with no session/transport it throws rather than returning an empty
/// page. An empty page means "the server says nothing changed"; silence from a
/// missing session means "we have no idea" — and reconciling against "no idea" as
/// though it were "nothing changed" is precisely how stale data gets blessed.
class RealOrderSnapshotRepository implements PosOrderBoardRepository {
  const RealOrderSnapshotRepository(this._transport, this._session);

  final SyncRpcTransport? _transport;
  final SyncSession? _session;

  @override
  Future<PosOrderBoardPage> fetchBoardPage(
    PosOrderBoardSection section, {
    PosSyncCursor? before,
    int limit = 100,
  }) async {
    final raw = await _read('pos_order_board_page', {
      'p_section': section.name,
      'p_before_at': before?.at.toUtc().toIso8601String(),
      'p_before_id': before?.id,
      'p_limit': limit,
    });
    final items = raw['orders'];
    final hasMore = raw['has_more'];
    const malformed = PosSnapshotException(PosSnapshotFailure.malformed);
    if (items is! List || hasMore is! bool || items.length > limit) {
      throw malformed;
    }
    final rows = <PosOrderBoardRow>[];
    for (final item in items) {
      if (item is! Map) throw malformed;
      final id = item['order_id'];
      final time = item['sort_at'];
      final revision = item['revision'];
      final name = item['customer_name'];
      final at = time is String ? DateTime.tryParse(time) : null;
      if (id is! String ||
          !_uuid.hasMatch(id) ||
          at == null ||
          !at.isUtc ||
          revision is! int ||
          revision < 0 ||
          (name != null && name is! String)) {
        throw malformed;
      }
      rows.add(
        PosOrderBoardRow(
          PosSyncCursor(at: at, id: id),
          revision,
          customerName: section == PosOrderBoardSection.open
              ? (name as String?)?.trim()
              : null,
        ),
      );
    }
    final nextAt = raw['next_before_at'];
    final nextId = raw['next_before_id'];
    if (!raw.containsKey('next_before_at') ||
        !raw.containsKey('next_before_id') ||
        (hasMore &&
            (rows.isEmpty ||
                nextId != rows.last.cursor.id ||
                nextAt is! String ||
                DateTime.tryParse(nextAt) != rows.last.cursor.at)) ||
        (!hasMore && (nextId != null || nextAt != null))) {
      throw malformed;
    }
    return PosOrderBoardPage(rows, hasMore: hasMore);
  }

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  @override
  Future<PosSnapshotPage> fetchChanges({
    PosSyncCursor? cursor,
    int limit = 50,
    int windowDays = 2,
  }) => _invoke(<String, dynamic>{
    'p_since_at': cursor?.at.toUtc().toIso8601String(),
    'p_since_id': cursor?.id,
    'p_limit': limit,
    'p_window_days': windowDays,
  });

  @override
  Future<PosSnapshotPage> fetchWindow({
    PosSyncCursor? before,
    int limit = 50,
    int windowDays = 2,
  }) => _invoke(<String, dynamic>{
    'p_before_at': before?.at.toUtc().toIso8601String(),
    'p_before_id': before?.id,
    'p_limit': limit,
    'p_window_days': windowDays,
  });

  @override
  Future<PosSnapshotPage> fetchOrders(List<String> orderIds) {
    final ids = orderIds.where((id) => id.trim().isNotEmpty).toList();
    if (ids.isEmpty)
      return Future<PosSnapshotPage>.value(PosSnapshotPage.empty);
    return _invoke(<String, dynamic>{
      'p_order_ids': ids,
      'p_limit': ids.length > 100 ? 100 : ids.length,
    });
  }

  Future<Map<dynamic, dynamic>> _read(
    String rpc,
    Map<String, dynamic> extra,
  ) async {
    final transport = _transport;
    final session = _session;
    if (transport == null || session == null) {
      throw const PosSnapshotException(
        PosSnapshotFailure.session,
        'no authenticated PIN session on a paired device',
      );
    }

    final Object? raw;
    try {
      raw = await transport.invoke(rpc, <String, dynamic>{
        'p_pin_session_id': session.pinSessionId,
        'p_device_id': session.deviceId,
        ...extra,
      });
    } on SyncTransportException catch (e) {
      throw PosSnapshotException(
        PosSnapshotFailure.transport,
        e.code ?? e.kind.name,
      );
    }

    if (raw is! Map) {
      throw const PosSnapshotException(PosSnapshotFailure.malformed);
    }
    if (raw['ok'] != true) {
      // invalid_session / invalid_cursor / invalid_limit / invalid_window all land
      // here. None is fixed by blindly retrying the same call.
      throw PosSnapshotException(
        PosSnapshotFailure.session,
        raw['error'] is String ? raw['error'] as String : null,
      );
    }

    return raw;
  }

  Future<PosSnapshotPage> _invoke(Map<String, dynamic> extra) async {
    final raw = await _read('pos_order_snapshots', extra);
    final list = raw['orders'];
    if (list is! List || raw['has_more'] is! bool) {
      throw const PosSnapshotException(PosSnapshotFailure.malformed);
    }

    // ATOMIC: one malformed row rejects the WHOLE page. A page is a coherent view
    // of the branch at a moment; applying the half we could parse and advancing
    // the cursor past the half we could not would silently lose those orders
    // forever — the cursor never goes back.
    final orders = <PosOrderSnapshot>[];
    for (final e in list) {
      final snap = PosOrderSnapshot.fromJson(e);
      if (snap == null) {
        throw const PosSnapshotException(PosSnapshotFailure.malformed);
      }
      orders.add(snap);
    }

    final hasMore = raw['has_more'] == true;
    final cursor = PosSyncCursor.fromJson(raw['next_cursor']);
    // A page that claims more but carries no usable cursor cannot be resumed.
    // Treating it as "the end" would silently truncate the feed.
    if (hasMore && cursor == null) {
      throw const PosSnapshotException(PosSnapshotFailure.malformed);
    }
    return PosSnapshotPage(
      orders: orders,
      hasMore: hasMore,
      nextCursor: cursor,
    );
  }
}
