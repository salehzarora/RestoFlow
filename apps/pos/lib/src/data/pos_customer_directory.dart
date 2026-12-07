import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import 'customer_phone.dart';
import 'order_submission.dart' show kCustomerNameMaxLength;

typedef CustomerDirectoryCursor = Map<String, dynamic>;

class CustomerDirectoryPage<T> {
  const CustomerDirectoryPage(this.rows, this.nextCursor);
  final List<T> rows;
  final CustomerDirectoryCursor? nextCursor;

  static CustomerDirectoryPage<T> decode<T>(
    Object? raw,
    T Function(Object?) decodeRow,
  ) {
    if (raw case {'rows': final List rows, 'next_cursor': final cursor}) {
      if (cursor == null ||
          (cursor is CustomerDirectoryCursor &&
              cursor.isNotEmpty &&
              rows.isNotEmpty)) {
        return CustomerDirectoryPage(
          rows.map(decodeRow).toList(growable: false),
          cursor as CustomerDirectoryCursor?,
        );
      }
    }
    throw const FormatException('Invalid directory page');
  }
}

class PosDirectoryCustomer {
  const PosDirectoryCustomer({
    required this.id,
    required this.name,
    required this.phone,
    required this.orderCount,
    required this.lastOrderAt,
    required this.revision,
  });
  final String id;
  final String name;
  final String? phone;
  final int orderCount;
  final DateTime? lastOrderAt;
  final int revision;

  static PosDirectoryCustomer decode(Object? raw) {
    if (raw
        case {
          'id': final String id,
          'name': final String name,
          'phone': final String? phone,
          'order_count': final int count,
          'last_order_at': final String? last,
          'revision': final int revision,
        }
        when id.isNotEmpty &&
            name.trim().isNotEmpty &&
            name.runes.length <= kCustomerNameMaxLength &&
            (phone == null || normalizeCustomerPhone(phone) != null) &&
            count >= 0 &&
            revision >= 0) {
      return PosDirectoryCustomer(
        id: id,
        name: name,
        phone: phone,
        orderCount: count,
        lastOrderAt: last == null ? null : _date(last),
        revision: revision,
      );
    }
    throw const FormatException('Invalid customer row');
  }
}

DateTime _date(String value) =>
    DateTime.tryParse(value) ??
    (throw const FormatException('Invalid order date'));

class CustomerHistoryOrder {
  const CustomerHistoryOrder({
    required this.id,
    required this.code,
    required this.date,
    required this.status,
    required this.type,
    required this.totalMinor,
    required this.currency,
    required this.items,
  });
  final String id;
  final String code;
  final DateTime date;
  final String status;
  final String type;
  final int totalMinor;
  final String currency;
  final List<CustomerHistoryItem> items;

  static CustomerHistoryOrder decode(Object? raw) {
    if (raw
        case {
          'order_id': final String id,
          'order_code': final String code,
          'created_at': final String date,
          'status': final String status,
          'order_type': final String type,
          'grand_total_minor': final int total,
          'currency_code': final String currency,
          'items': final List items,
        }
        when id.isNotEmpty &&
            code.isNotEmpty &&
            currency.isNotEmpty &&
            total >= 0) {
      return CustomerHistoryOrder(
        id: id,
        code: code,
        date: _date(date),
        status: status,
        type: type,
        totalMinor: total,
        currency: currency,
        items: items.map(CustomerHistoryItem.decode).toList(growable: false),
      );
    }
    throw const FormatException('Invalid order row');
  }
}

typedef CustomerHistoryModifier = ({String name, int quantity});

class CustomerHistoryItem {
  const CustomerHistoryItem(
    this.name,
    this.quantity,
    this.modifiers,
    this.note,
  );
  final String name;
  final int quantity;
  final List<CustomerHistoryModifier> modifiers;
  final String? note;

  static CustomerHistoryItem decode(Object? raw) {
    if (raw case {
      'name': final String name,
      'quantity': final int quantity,
      'modifiers': final List modifiers,
    } when name.isNotEmpty && quantity > 0) {
      final options = <CustomerHistoryModifier>[];
      for (final option in modifiers) {
        if (option case {
          'name': final String label,
          'quantity': final int count,
        } when label.isNotEmpty && count > 0) {
          options.add((name: label, quantity: count));
        } else {
          throw const FormatException('Invalid order modifier');
        }
      }
      final note = raw['note'];
      if (note == null || note is String) {
        return CustomerHistoryItem(name, quantity, options, note as String?);
      }
    }
    throw const FormatException('Invalid order item');
  }
}

class PosCustomerDirectoryRepository {
  const PosCustomerDirectoryRepository(
    this._transport,
    this._pin, {
    this.isCurrent,
  });
  final SyncRpcTransport _transport;
  final String _pin;
  final bool Function()? isCurrent;

  void _requireCurrent() {
    if (isCurrent?.call() == false) {
      throw const SyncTransportException(SyncTransportErrorKind.auth);
    }
  }

  Future<CustomerDirectoryPage<PosDirectoryCustomer>> search(
    String query, {
    CustomerDirectoryCursor? cursor,
    int limit = 25,
  }) async {
    _requireCurrent();
    final raw = await _transport.invoke('pos_customer_directory', {
      'p_pin_session_id': _pin,
      'p_query': query.trim(),
      'p_cursor': cursor,
      'p_limit': limit,
    });
    _requireCurrent();
    return CustomerDirectoryPage.decode(raw, PosDirectoryCustomer.decode);
  }

  Future<CustomerDirectoryPage<CustomerHistoryOrder>> history(
    String customerId, {
    CustomerDirectoryCursor? cursor,
    int limit = 25,
  }) async {
    _requireCurrent();
    final raw = await _transport.invoke('pos_customer_history', {
      'p_pin_session_id': _pin,
      'p_customer_id': customerId,
      'p_cursor': cursor,
      'p_limit': limit,
    });
    _requireCurrent();
    return CustomerDirectoryPage.decode(raw, CustomerHistoryOrder.decode);
  }

  Future<void> update(
    PosDirectoryCustomer customer,
    String name,
    String? phone,
  ) async {
    _requireCurrent();
    final raw = await _transport.invoke('pos_customer_update', {
      'p_pin_session_id': _pin,
      'p_customer_id': customer.id,
      'p_expected_revision': customer.revision,
      'p_name': name,
      'p_phone': phone,
    });
    if (raw case {
      'ok': true,
      'revision': final int revision,
    } when revision >= customer.revision)
      return;
    throw const FormatException('Unconfirmed customer update');
  }
}
