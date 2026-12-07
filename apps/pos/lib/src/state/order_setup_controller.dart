import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';

import '../data/customer_phone.dart';
import '../data/demo_tables.dart';
import '../data/order_submission.dart' show normalizeCustomerName;
import 'pos_session.dart';
import 'table_operations_controller.dart';

/// Immutable selection state for the active order's service mode (RF-114): the
/// chosen [OrderType] and, for dine-in, the assigned [DemoTable].
///
/// In-memory only — this is the UI draft selection. Real persistence and the
/// server `assign_table` RPC are deferred (see [TablesRepository]).
class OrderSetupState {
  const OrderSetupState({
    required this.orderType,
    this.assignedTable,
    this.customerName,
    this.customerPhoneInput = '',
  });

  final OrderType orderType;
  final DemoTable? assignedTable;

  /// ORDER-CUSTOMER-001: the OPTIONAL customer display name for this order
  /// (already trimmed + empty->null). Never gates submit — it is purely
  /// additive metadata that flows to the receipt + the kitchen ticket.
  final String? customerName;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: the OPTIONAL customer phone as the
  /// cashier is typing it (raw text, so the field can echo it + show an inline
  /// error). Empty means "no phone". Derived values below expose the stored
  /// [customerPhone] and the [customerPhoneError] for the UI. Never gates submit
  /// unless a NON-EMPTY value is malformed (see [hasBlockingCustomerPhone]).
  final String customerPhoneInput;

  /// The validated phone to submit/persist: the trimmed display form when the
  /// input is a valid phone, else null (empty OR invalid).
  String? get customerPhone => normalizeCustomerPhone(customerPhoneInput);

  /// The validation error for the current input, or null when it is valid/empty.
  CustomerPhoneError? get customerPhoneError =>
      validateCustomerPhone(customerPhoneInput).error;

  /// True when the input is a NON-EMPTY malformed phone — the ONLY case that
  /// blocks submit (an empty or valid phone never does).
  bool get hasBlockingCustomerPhone => customerPhoneError != null;

  /// Dine-in orders must carry a table before they can be submitted (RF-035).
  bool get requiresTable => orderType == OrderType.dineIn;

  bool get hasTable => assignedTable != null;

  /// True when the selection is complete enough to submit: takeaway always,
  /// dine-in only once a table is assigned.
  bool get isReadyToSubmit => !requiresTable || hasTable;

  /// True when the cashier must still be warned that a dine-in order needs a
  /// table.
  bool get needsTableWarning => requiresTable && !hasTable;
}

/// Holds the active order's [OrderSetupState] (RF-114). Switching to takeaway
/// clears any assigned table (takeaway never carries one — RF-035); switching
/// to dine-in leaves the table unassigned until the cashier picks one.
///
/// In-memory demo only — no backend, no persistence, no sync.
class OrderSetupController extends Notifier<OrderSetupState> {
  @override
  OrderSetupState build() =>
      const OrderSetupState(orderType: OrderType.takeaway);

  void setOrderType(OrderType orderType) {
    if (orderType == state.orderType) return;
    // Takeaway must not carry a table; dine-in starts unassigned. The optional
    // customer name + phone are order-level, so they SURVIVE an order-type switch.
    state = OrderSetupState(
      orderType: orderType,
      customerName: state.customerName,
      customerPhoneInput: state.customerPhoneInput,
    );
  }

  /// Assigns [table] to a dine-in order. No-op unless the order is dine-in and
  /// the table is assignable (available) — occupied/blocked tables are rejected.
  void assignTable(DemoTable table) {
    if (state.orderType != OrderType.dineIn) return;
    if (!table.isAssignable) return;
    state = OrderSetupState(
      orderType: OrderType.dineIn,
      assignedTable: table,
      customerName: state.customerName,
      customerPhoneInput: state.customerPhoneInput,
    );
  }

  void clearTable() {
    if (!state.hasTable) return;
    state = OrderSetupState(
      orderType: state.orderType,
      customerName: state.customerName,
      customerPhoneInput: state.customerPhoneInput,
    );
  }

  /// ORDER-CUSTOMER-001: sets the OPTIONAL customer name (trim + empty->null +
  /// <=80). Never affects order type / table / submit-readiness.
  void setCustomerName(String? value) {
    final normalized = normalizeCustomerName(value);
    if (normalized == state.customerName) return;
    state = OrderSetupState(
      orderType: state.orderType,
      assignedTable: state.assignedTable,
      customerName: normalized,
      customerPhoneInput: state.customerPhoneInput,
    );
  }

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: sets the OPTIONAL customer phone from
  /// the raw field input. Stores the raw text so the field can echo it + show an
  /// inline error; the stored/sent value is derived (trim + empty->null +
  /// validated). Never affects order type / table.
  void setCustomerPhone(String value) {
    if (value == state.customerPhoneInput) return;
    state = OrderSetupState(
      orderType: state.orderType,
      assignedTable: state.assignedTable,
      customerName: state.customerName,
      customerPhoneInput: value,
    );
  }

  /// Apply the cashier's chosen suggestion as one draft update.
  void selectCustomer({required String name, required String? phone}) {
    final displayName = normalizeCustomerName(name);
    final displayPhone = validateCustomerPhone(phone);
    if (displayName == null || !displayPhone.isAcceptable) return;
    state = OrderSetupState(
      orderType: state.orderType,
      assignedTable: state.assignedTable,
      customerName: displayName,
      customerPhoneInput: displayPhone.value ?? '',
    );
  }

  /// Resets to the default (takeaway, no table, no customer name/phone) — used
  /// after submit / new order. build() yields empty customerPhoneInput, so the
  /// field auto-clears.
  void reset() => state = build();
}

final orderSetupControllerProvider =
    NotifierProvider<OrderSetupController, OrderSetupState>(
      OrderSetupController.new,
    );

/// The tables repository (RF-114). Selects by client runtime mode (M7): the
/// in-memory [DemoTablesStore] in demo mode (the DEFAULT), or the REAL
/// `public.pos_tables` read over the paired device's authenticated transport +
/// PIN session (demo-readiness sprint; fail-closed without either). Tests can
/// override this provider or [runtimeConfigProvider] to force a mode.
final tablesRepositoryProvider = Provider<TablesRepository>((ref) {
  final cfg = ref.watch(runtimeConfigProvider);
  if (cfg.isDemoMode) {
    // PILOT-OPERATIONS-CORRECTIONS-001: feed the demo table-ops overlay so a demo
    // manual-status change / link / unlink is reflected on the next load.
    final ops = ref.watch(demoTableOpsProvider);
    return DemoTablesStore(
      manualOverrides: ops.manualStatus,
      groupOverrides: ops.groupOf,
    );
  }
  return RealTablesRepository(
    ref.watch(posAuthTransportProvider),
    ref.watch(posSyncSessionProvider),
  );
});

/// Loads the branch's tables for the picker. Async to mirror the future backend
/// read; resolves immediately for the demo store.
///
/// PILOT-OPERATIONS-CORRECTIONS-001 (A4): the SINGLE point where linked-table GROUP
/// aggregation is applied, so every consumer (floor read, picker, table-operations
/// sheet) sees each group as ONE unit — every member carrying the group-wide effective
/// state and active dine-in count, never a free-looking peer of an occupied group.
/// 027: the ONE tables read — rows + visual fixture catalog from the same
/// `pos_tables` envelope (a single invoke; never a second round trip).
final tablesSnapshotProvider = FutureProvider.autoDispose<PosFloorSnapshot>((
  ref,
) async {
  final snapshot = await ref
      .watch(tablesRepositoryProvider)
      .loadFloorSnapshot();
  return PosFloorSnapshot(
    tables: withGroupAggregation(snapshot.tables),
    floorElements: snapshot.floorElements,
  );
});

final tablesProvider = FutureProvider.autoDispose<List<DemoTable>>(
  (ref) async => (await ref.watch(tablesSnapshotProvider.future)).tables,
);

/// 027: the READ-ONLY fixture layer for the POS floor surfaces. Degrades to
/// nothing while loading/failed — decoration never gates a picker.
final floorElementsProvider = Provider.autoDispose<List<PosFloorElement>>(
  (ref) => ref
      .watch(tablesSnapshotProvider)
      .maybeWhen(data: (s) => s.floorElements, orElse: () => const []),
);
