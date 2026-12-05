/// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 — the manager's
/// evidence-bound free of a LIVE card attempt (`free_order`, API_CONTRACT
/// §4.55.6), as the POS offers it.
///
/// The server decides: it re-proves a `manager`-or-higher session, refuses an
/// attempt that is not LIVE `unknown` / `released`, one whose provider answer
/// says a charge may exist (the proposed no-charge free of an unreadable reply
/// aside, [providerCardMayBeFreed]), one never looked up, and evidence that is
/// not a provider report or back-office confirmation with a reference and a
/// reason.
/// A free never asserts a decline: the attempt keeps its state, and a later
/// provider approval is a reconciliation incident that is never recorded here.
/// This file only says when the POS offers the action and what a well-formed
/// confirmation looks like; nothing here is kept on the device.
library;

import 'package:flutter/foundation.dart' show immutable;

import 'provider_card_attempt.dart';

/// Where the manager's confirmation that no charge exists comes from
/// (`confirmation_source`; API §4.55.6). No other source exists.
enum ProviderCardFreeSource {
  providerReport('provider_report'),
  providerBackOffice('provider_back_office');

  const ProviderCardFreeSource(this.wire);
  final String wire;
}

/// The longest `confirmation_reference` and `reason` the server accepts
/// (`app.card_safe_text_failure`; `text_policy.mjs` FIELDS).
const int kProviderCardFreeReferenceMax = 64;
const int kProviderCardFreeReasonMax = 200;

final RegExp _referenceCharset = RegExp(r'^[A-Za-z0-9._:/-]+$');
final RegExp _digit = RegExp(r'\p{Nd}', unicode: true);
final RegExp _visible = RegExp(r'[\p{L}\p{N}]', unicode: true);
final RegExp _control = RegExp(r'\p{Cc}', unicode: true);

int _digits(String v) => _digit.allMatches(v).length;

/// Whether [value], trimmed, can be a `confirmation_reference`: 1 to 64 of
/// `A-Z a-z 0-9 . _ : / -` and fewer than 12 digits. A first check only: the
/// server applies its full rule (NFKC, the masked-card pattern) and refuses
/// anything else.
bool providerCardFreeReferenceOk(String value) {
  final v = value.trim();
  final n = v.runes.length;
  return n >= 1 &&
      n <= kProviderCardFreeReferenceMax &&
      _referenceCharset.hasMatch(v) &&
      _digits(v) < 12;
}

/// Whether [value], trimmed, can be the manager's `reason`: 1 to 200
/// characters with a visible letter or digit, no control character and fewer
/// than 12 digits. A first check only, as for the reference.
bool providerCardFreeReasonOk(String value) {
  final v = value.trim();
  final n = v.runes.length;
  return n >= 1 &&
      n <= kProviderCardFreeReasonMax &&
      _visible.hasMatch(v) &&
      !_control.hasMatch(v) &&
      _digits(v) < 12;
}

/// The manager's documented confirmation that the provider holds no charge
/// for this card request. Built only from values that pass the first checks.
@immutable
class ProviderCardFreeEvidence {
  const ProviderCardFreeEvidence._(this.source, this.reference, this.reason);

  /// The evidence, trimmed, or null when either value fails its first check.
  static ProviderCardFreeEvidence? tryCreate({
    required ProviderCardFreeSource source,
    required String reference,
    required String reason,
  }) {
    if (!providerCardFreeReferenceOk(reference) ||
        !providerCardFreeReasonOk(reason)) {
      return null;
    }
    return ProviderCardFreeEvidence._(source, reference.trim(), reason.trim());
  }

  final ProviderCardFreeSource source;
  final String reference;
  final String reason;

  /// The attempt-specific fields of the `free_order` body (the session fields
  /// are added at send time and never kept).
  Map<String, dynamic> bodyFields(String attemptId) => <String, dynamic>{
    'attempt_id': attemptId,
    'reason': reason,
    'confirmation_source': source.wire,
    'confirmation_reference': reference,
  };
}

/// Whether the POS offers the manager's free for [a] (API §4.55.6): a LIVE
/// attempt the server last reported `unknown` or `released` — unresolved,
/// unrecorded, with no local safety stop — that is still in progress, or
/// whose only reported anomaly is `out_of_contract` (a provider reply that
/// could not be read; the no-charge free of **D-074**, a direction accepted by
/// decision 037 and in force only once its migration is applied). The server
/// alone decides: on every free, a reference no other attempt carries; for
/// that anomaly, also no provider evidence of a charge ever stored (no
/// authorization, voucher, deposit, success return code or approving / open
/// class), the start window over and a lookup at or after both its end and
/// the attempt's leaving `sent`; otherwise it answers `charge_may_exist` or
/// `confirmation_required` and nothing changes. Every other anomaly code is
/// never offered: it stays with the provider and the operator's void or
/// refund.
bool providerCardMayBeFreed(ProviderCardAttempt a) {
  final f = a.server;
  if (!a.isLive ||
      f == null ||
      a.closed != null ||
      a.safetyStop != null ||
      a.payment != null ||
      f.recorded ||
      f.resolution != null ||
      (f.state != 'unknown' && f.state != 'released')) {
    return false;
  }
  return f.classification == 'in_progress' ||
      (f.classification == 'provider_anomaly' &&
          f.anomalyCode == 'out_of_contract');
}
