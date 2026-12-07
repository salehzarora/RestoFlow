import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pos_customer_directory.dart';
import 'pos_customer_suggestions.dart' show posCustomerSuggestionsScopeProvider;
import 'pos_session.dart';

/// Pages are held only while the signed-in cashier is viewing the directory.
final posCustomerDirectoryRepositoryProvider =
    Provider<PosCustomerDirectoryRepository?>((ref) {
      final scope = ref.watch(posCustomerSuggestionsScopeProvider);
      final session = ref.watch(posSyncSessionProvider);
      final transport = ref.watch(posAuthTransportProvider);
      if (scope == null || session == null || transport == null) return null;
      return PosCustomerDirectoryRepository(
        transport,
        session.pinSessionId,
        isCurrent: () => ref.read(posCustomerSuggestionsScopeProvider) == scope,
      );
    });
