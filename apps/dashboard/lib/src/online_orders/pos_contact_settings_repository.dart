import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'cashier_shift_ring_repository.dart' show RingOwnerAuthentication;

enum ContactSettingsFailure { unauthorized, stale, invalid, unavailable }

typedef PosContactValues = ({
  bool enabled,
  String language,
  String contact,
  String ready,
  String dispatched,
});

typedef PosContactSettings = ({String? revision, PosContactValues values});

extension ContactValues on PosContactValues {
  String template(PosContactMessage kind) => switch (kind) {
    PosContactMessage.contact => contact,
    PosContactMessage.ready => ready,
    PosContactMessage.dispatched => dispatched,
  };

  bool get valid =>
      const {'ar', 'he', 'en'}.contains(language) &&
      PosContactMessage.values.every(
        (kind) => validPosContactTemplate(template(kind)),
      );

  Map<String, dynamic> toConfig() => {
    'enabled': enabled,
    'language': language,
    'contact_template': contact,
    'ready_template': ready,
    'dispatched_template': dispatched,
  };
}

/// Keep the branch and authenticated owner fixed for the entire edit,
/// including while a remote call is in flight. No customer records are read.
class PosContactSettingsRepository {
  PosContactSettingsRepository({
    required SyncRpcTransport transport,
    required RingOwnerAuthentication auth,
    required this.organizationId,
    required this.restaurantId,
    required this.branchId,
  }) : _transport = transport,
       _auth = auth,
       _subject = auth.subject;

  final SyncRpcTransport _transport;
  final RingOwnerAuthentication _auth;
  final String? _subject;
  final String organizationId, restaurantId, branchId;

  bool get currentOwner =>
      _subject != null && _subject.isNotEmpty && _subject == _auth.subject;

  static final _revision = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<PosContactSettings> read() => _request();

  Future<PosContactSettings> save(PosContactSettings draft) => _request(draft);

  Future<PosContactSettings> _request([PosContactSettings? draft]) async {
    if (!currentOwner) throw ContactSettingsFailure.unauthorized;
    if (draft != null &&
        (!draft.values.valid ||
            (draft.revision != null && !_revision.hasMatch(draft.revision!)))) {
      throw ContactSettingsFailure.invalid;
    }
    final Object? result;
    try {
      result = await _transport
          .invoke(
            draft == null
                ? 'get_pos_contact_settings'
                : 'set_pos_contact_settings',
            {
              'p_org': organizationId,
              'p_restaurant': restaurantId,
              'p_branch': branchId,
              if (draft != null) ...{
                'p_revision': draft.revision,
                'p_config': draft.values.toConfig(),
              },
            },
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      if (!currentOwner ||
          e is SyncTransportException &&
              (e.kind == SyncTransportErrorKind.auth || e.code == '42501')) {
        throw ContactSettingsFailure.unauthorized;
      }
      throw ContactSettingsFailure.unavailable;
    }
    if (!currentOwner) throw ContactSettingsFailure.unauthorized;
    if (result is! Map) throw ContactSettingsFailure.unavailable;
    if (result['ok'] == false) {
      throw switch (result['error']) {
        'unauthorized' => ContactSettingsFailure.unauthorized,
        'stale' => ContactSettingsFailure.stale,
        'invalid_request' => ContactSettingsFailure.invalid,
        _ => ContactSettingsFailure.unavailable,
      };
    }
    if (result case {
      'branch_id': final String branch,
      'revision': final String? revision,
      'enabled': final bool enabled,
      'language': final String language,
      'contact_template': final String contact,
      'ready_template': final String ready,
      'dispatched_template': final String dispatched,
    }) {
      if (branch != branchId) throw ContactSettingsFailure.unauthorized;
      final values = (
        enabled: enabled,
        language: language,
        contact: contact,
        ready: ready,
        dispatched: dispatched,
      );
      if (values.valid &&
          (revision == null || _revision.hasMatch(revision)) &&
          (draft == null ||
              (revision != null &&
                  revision != draft.revision &&
                  values == draft.values))) {
        return (revision: revision, values: values);
      }
    }
    throw ContactSettingsFailure.unavailable;
  }
}
