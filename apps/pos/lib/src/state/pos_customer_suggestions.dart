import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/customer_phone.dart';
import '../data/pos_customer_directory.dart';
import '../data/order_submission.dart' show kCustomerNameMaxLength;
import 'pos_device_context.dart';
import 'pos_offline_state.dart';
import 'pos_session.dart';
import 'pos_sync_scope_provider.dart';

class PosCustomerSuggestion {
  const PosCustomerSuggestion({required this.name, required this.phone});

  final String name;
  final String? phone;
}

final _searchCharacter = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// The phone's display format stays on the order. Only its search key is folded.
String? posCustomerSuggestionPrefix(String input, {required bool byPhone}) {
  final trimmed = input.trim();
  if (!byPhone) {
    final name = trimmed.replaceAll(RegExp(r'\s+'), ' ');
    return name.runes.length <= kCustomerNameMaxLength &&
            _searchCharacter.hasMatch(name)
        ? name
        : null;
  }
  if (trimmed.length > kCustomerPhoneMaxLength ||
      !RegExp(r'^[0-9٠-٩۰-۹+() -]+$').hasMatch(trimmed)) {
    return null;
  }
  final digits = posCustomerPhoneAsciiDigits(
    trimmed.replaceAll(RegExp(r'[+() -]'), ''),
  );
  return digits.length >= 4 ? digits : null;
}

/// Suggestions are ephemeral. A change of pairing, PIN, branch or offline
/// state must invalidate even a response already in flight.
final posCustomerSuggestionsScopeProvider = Provider<String?>((ref) {
  final scope = ref.watch(posSyncScopeProvider);
  final pin = ref.watch(posSyncSessionProvider);
  final device = ref.watch(posDeviceContextProvider);
  final online = ref.watch(
    posOfflineModeProvider.select(
      (state) => state.phase == PosOfflinePhase.online,
    ),
  );
  if (!online ||
      scope == null ||
      pin == null ||
      device == null ||
      !device.isPaired ||
      device.deviceType != 'pos' ||
      device.deviceId != pin.deviceId ||
      device.deviceSessionId == null) {
    return null;
  }
  return '${scope.key}|${device.deviceSessionId}|${pin.pinSessionId}';
});

typedef PosCustomerSuggestionsLookup =
    Future<List<PosCustomerSuggestion>> Function(
      String query, {
      required bool byPhone,
    });

final posCustomerSuggestionsLookupProvider =
    Provider<PosCustomerSuggestionsLookup>((ref) {
      final scope = ref.watch(posCustomerSuggestionsScopeProvider);
      final pin = ref.watch(posSyncSessionProvider);
      final transport = ref.watch(posAuthTransportProvider);
      return (query, {required byPhone}) async {
        final prefix = posCustomerSuggestionPrefix(query, byPhone: byPhone);
        if (prefix == null ||
            scope == null ||
            pin == null ||
            transport == null) {
          return const [];
        }
        final directory = PosCustomerDirectoryRepository(
          transport,
          pin.pinSessionId,
        );
        final page = await directory.search(prefix, limit: 5);
        return [
          for (final row in page.rows.take(5))
            if (row.name.trim().isNotEmpty &&
                row.name.runes.length <= kCustomerNameMaxLength &&
                (row.phone == null ||
                    normalizeCustomerPhone(row.phone) != null) &&
                (!byPhone || row.phone != null))
              PosCustomerSuggestion(name: row.name, phone: row.phone),
        ];
      };
    });
