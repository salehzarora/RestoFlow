// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: the manager's
// evidence-bound free of a LIVE card attempt (`free_order`, API_CONTRACT
// §4.55.6) on the POS — when it is offered, the first checks of the evidence,
// the exact body, the manager proof and the fresh provider word that come
// before it, every closed refusal and the uncertain answer, and the card view's
// action and dialog; and the no-charge free of an out_of_contract anomaly
// and the one-reference-one-attempt rule of every free (D-074, decision 037
// section 3) against a fake of that server and of the merged one. Fake Edge
// only; the server decides.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/order_identity.dart';
import 'package:restoflow_pos/src/data/provider_card_attempt.dart';
import 'package:restoflow_pos/src/data/provider_card_free.dart';
import 'package:restoflow_pos/src/data/provider_card_store.dart'
    show resetProviderCardStoreChainsForTest;
import 'package:restoflow_pos/src/state/discount_controller.dart'
    show staffCapabilitiesProvider;
import 'package:restoflow_pos/src/state/provider_card_controller.dart';
import 'package:restoflow_pos/src/widgets/provider_card_payment_view.dart';

import 'support/provider_card_fakes.dart';

class _World {
  _World(this.c, this.server);
  final ProviderContainer c;
  final CardServerFake server;

  ProviderCardController get ctrl =>
      c.read(providerCardControllerProvider.notifier);
  ProviderCardState get state => c.read(providerCardControllerProvider);
  ProviderCardAttempt? get attempt =>
      state.currentFor(PosOrderIdentity.server(kCardOrder), includeTest: true);
  String get id => attempt!.attemptId;
  FakeCardAttempt get row => server.attempts[id]!;

  Future<void> start() async {
    final r = await ctrl.start(
      identity: PosOrderIdentity.server(kCardOrder),
      orderId: kCardOrder,
      orderNumber: '#A1',
      amountMinor: 1200,
      currencyCode: 'ILS',
      expectedRevision: 7,
      mode: ProviderCardMode.live,
    );
    expect(r, ProviderCardStartRequest.started);
  }

  /// The attempt goes `unknown` on the server and the POS has read it.
  Future<void> toUnknown() async {
    server.nextLookupState[id] = 'unknown';
    await ctrl.checkStatus(id);
    expect(attempt!.server!.state, 'unknown');
  }

  /// The server reports the anomaly [code] (`unknown`, a charge may exist)
  /// and the POS has read it.
  Future<void> toAnomaly(String code) async {
    row
      ..state = 'unknown'
      ..chargeMayExist = true
      ..anomalyCode = code;
    await ctrl.checkStatus(id);
    expect(attempt!.server!.anomalyCode, code);
    expect(attempt!.phase, ProviderCardPhase.reconciliation);
  }
}

Future<_World> _world({String role = 'manager'}) async {
  final server = CardServerFake(role: role);
  final c = cardContainer(server: server, prefs: await freshCardPrefs());
  await c.read(staffCapabilitiesProvider.future);
  await c.read(providerCardControllerProvider.notifier).ensureHydrated();
  return _World(c, server);
}

ProviderCardFreeEvidence _evidence() => ProviderCardFreeEvidence.tryCreate(
  source: ProviderCardFreeSource.providerBackOffice,
  reference: ' ZC-BO/2026-12-05:A1 ',
  reason: ' Provider back office shows no charge ',
)!;

ProviderCardAttempt _with(ProviderCardServerFacts facts) =>
    ProviderCardAttempt.create(
      attemptId: cardV4(9),
      organizationId: kCardScope.organizationId,
      restaurantId: kCardScope.restaurantId,
      branchId: kCardScope.branchId,
      deviceId: kCardDevice,
      orderId: kCardOrder,
      orderNumber: '#A1',
      mode: facts.familyMode,
      amountMinor: 1200,
      currencyCode: 'ILS',
      expectedRevision: facts.familyMode == ProviderCardMode.live ? 7 : null,
      employeeProfileId: 'emp',
      now: kCardNow,
    ).copyWith(
      server: facts,
      startMayHaveExecuted: true,
      updatedAt: kCardNow.toIso8601String(),
    );

ProviderCardServerFacts _facts(
  String state,
  String classification, {
  String? anomaly,
  String? resolution,
  bool recorded = false,
}) => ProviderCardServerFacts(
  state: state,
  classification: classification,
  recorded: recorded,
  refusalCode: null,
  anomalyCode: anomaly,
  resolution: resolution,
  recoverable: null,
  resumeCount: null,
  paymentId: null,
  serverTs: '2026-10-30T12:00:00Z',
);

void main() {
  setUp(() {
    resetProviderCardStoreChainsForTest();
    installNoNetworkGuard();
  });

  group('the evidence\'s first checks', () {
    test(
      'reference: 1-64 of A-Z a-z 0-9 . _ : / - and fewer than 12 digits',
      () {
        expect(providerCardFreeReferenceOk('ZC-12345'), isTrue);
        expect(providerCardFreeReferenceOk('  a.b_c:d/e-f  '), isTrue);
        expect(providerCardFreeReferenceOk('x' * 64), isTrue);
        expect(providerCardFreeReferenceOk('x' * 65), isFalse);
        expect(providerCardFreeReferenceOk(''), isFalse);
        expect(providerCardFreeReferenceOk('   '), isFalse);
        expect(providerCardFreeReferenceOk('ZC 123'), isFalse, reason: 'space');
        expect(providerCardFreeReferenceOk('ZC#1'), isFalse);
        expect(providerCardFreeReferenceOk('אסמכתה'), isFalse);
        expect(providerCardFreeReferenceOk('12345678901'), isTrue);
        expect(providerCardFreeReferenceOk('123456789012'), isFalse);
        expect(providerCardFreeReferenceOk('1234-5678-9012'), isFalse);
      },
    );

    test('reason: 1-200 characters, a letter or digit, no control character, '
        'fewer than 12 digits', () {
      expect(providerCardFreeReasonOk('Provider confirmed no charge'), isTrue);
      expect(providerCardFreeReasonOk('אין חיוב לפי הספק'), isTrue);
      expect(providerCardFreeReasonOk('لا يوجد خصم'), isTrue);
      expect(providerCardFreeReasonOk('x' * 200), isTrue);
      expect(providerCardFreeReasonOk('x' * 201), isFalse);
      expect(providerCardFreeReasonOk('   '), isFalse);
      expect(providerCardFreeReasonOk('...'), isFalse);
      expect(providerCardFreeReasonOk('no\u0007charge'), isFalse);
      expect(providerCardFreeReasonOk('card 4580 1234 5678 9012'), isFalse);
    });

    test('tryCreate trims both values and needs both to pass', () {
      final e = _evidence();
      expect(e.reference, 'ZC-BO/2026-12-05:A1');
      expect(e.reason, 'Provider back office shows no charge');
      expect(e.source.wire, 'provider_back_office');
      expect(
        ProviderCardFreeEvidence.tryCreate(
          source: ProviderCardFreeSource.providerReport,
          reference: 'bad ref',
          reason: 'fine',
        ),
        isNull,
      );
      expect(
        ProviderCardFreeEvidence.tryCreate(
          source: ProviderCardFreeSource.providerReport,
          reference: 'ok',
          reason: '',
        ),
        isNull,
      );
      expect(ProviderCardFreeSource.providerReport.wire, 'provider_report');
    });
  });

  group('when the free is offered', () {
    test('LIVE unknown / released in progress, or an out_of_contract anomaly '
        '(D-074); nothing else', () {
      expect(
        providerCardMayBeFreed(_with(_facts('unknown', 'in_progress'))),
        isTrue,
      );
      expect(
        providerCardMayBeFreed(_with(_facts('released', 'in_progress'))),
        isTrue,
      );
      for (final state in <String>['unknown', 'released']) {
        for (final code in kProviderCardAnomalyCodes) {
          expect(
            providerCardMayBeFreed(
              _with(_facts(state, 'provider_anomaly', anomaly: code)),
            ),
            code == 'out_of_contract',
            reason: '$state / $code: only an unreadable reply may be freed',
          );
        }
      }
      expect(
        providerCardMayBeFreed(_with(_facts('approved', 'orphan_approved'))),
        isFalse,
        reason: 'an orphan approval is never freed',
      );
      expect(
        providerCardMayBeFreed(_with(_facts('sent', 'in_progress'))),
        isFalse,
        reason: 'inside the start window',
      );
      expect(
        providerCardMayBeFreed(
          _with(_facts('approved', 'approved_unrecorded')),
        ),
        isFalse,
      );
      expect(
        providerCardMayBeFreed(_with(_facts('declined', 'declined'))),
        isFalse,
      );
      expect(
        providerCardMayBeFreed(_with(_facts('unknown', 'freed'))),
        isFalse,
        reason: 'already freed',
      );
      expect(
        providerCardMayBeFreed(
          _with(_facts('unknown', 'resolved', resolution: 'provider_voided')),
        ),
        isFalse,
      );
      expect(
        providerCardMayBeFreed(_with(_facts('unknown', 'test_unknown'))),
        isFalse,
        reason: 'a TEST attempt holds no order',
      );
    });
  });

  group('the manager free (controller)', () {
    test('a manager frees an unknown attempt: proof, a fresh operator check, '
        'then ONE free_order with the exact body; the order is unlocked, the '
        'state is unchanged', () async {
      final w = await _world();
      await w.start();
      await w.toUnknown();
      final before = w.server.edgeBodies.length;
      await w.ctrl.freeOrder(w.id, _evidence());
      final sent = w.server.edgeBodies.sublist(before);
      expect(sent.map((b) => b['action']), <String>['status', 'free_order']);
      expect(sent.first['source'], 'operator');
      final free = sent.last;
      expect(free.keys.toSet(), <String>{
        'action',
        'pin_session_id',
        'device_id',
        'device_session_token',
        'attempt_id',
        'reason',
        'confirmation_source',
        'confirmation_reference',
      });
      expect(free['attempt_id'], w.id);
      expect(free['confirmation_source'], 'provider_back_office');
      expect(free['confirmation_reference'], 'ZC-BO/2026-12-05:A1');
      expect(free['reason'], 'Provider back office shows no charge');
      expect(free['device_id'], kCardDevice);
      expect(w.server.freeEvidence, hasLength(1));
      expect(w.attempt!.server!.classification, 'freed');
      expect(w.attempt!.server!.state, 'unknown', reason: 'never a decline');
      expect(w.attempt!.phase, ProviderCardPhase.freed);
      expect(w.attempt!.isOpen, isFalse);
      expect(w.state.notes[w.id], isNull);
      expect(w.state.busy[w.id], isNull);
    });

    test('a released attempt is freed the same way', () async {
      final w = await _world();
      await w.start();
      await w.ctrl.release(w.id);
      expect(w.attempt!.phase, ProviderCardPhase.released);
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.attempt!.phase, ProviderCardPhase.freed);
      expect(w.server.edgeCount('free_order'), 1);
    });

    test(
      'a cashier session: managerRequired, and nothing reaches the Edge',
      () async {
        final w = await _world(role: 'cashier');
        await w.start();
        await w.toUnknown();
        final before = w.server.edgeBodies.length;
        await w.ctrl.freeOrder(w.id, _evidence());
        expect(w.server.edgeBodies.length, before);
        expect(w.state.notes[w.id], ProviderCardNote.managerRequired);
        expect(w.attempt!.phase, ProviderCardPhase.waiting);
      },
    );

    test('not offered, nothing sent: a sent attempt (inside its start '
        'window), an approved one, a declined one', () async {
      final w = await _world();
      await w.start();
      final before = w.server.edgeBodies.length;
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.server.edgeBodies.length, before, reason: 'state sent');
      w.server.nextLookupState[w.id] = 'approved';
      await w.ctrl.checkStatus(w.id);
      final afterApproved = w.server.edgeBodies.length;
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.server.edgeCount('free_order'), 0);
      expect(
        w.server.edgeBodies.length,
        afterApproved,
        reason: 'an approval is never freed',
      );
    });

    test('the fresh check finds an approval: no free_order is sent and the '
        'approval stands', () async {
      final w = await _world();
      await w.start();
      await w.toUnknown();
      w.server.nextLookupState[w.id] = 'approved';
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.server.edgeCount('free_order'), 0);
      expect(w.attempt!.server!.state, 'approved');
      expect(w.state.notes[w.id], ProviderCardNote.freeNotFreeable);
    });

    test('the fresh check finds a decline: no free_order is sent', () async {
      final w = await _world();
      await w.start();
      await w.toUnknown();
      w.server.nextLookupState[w.id] = 'declined';
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.server.edgeCount('free_order'), 0);
      expect(w.attempt!.phase, ProviderCardPhase.declined);
    });

    for (final code in kProviderCardAnomalyCodes.where(
      (c) => c != 'out_of_contract',
    )) {
      test('a $code anomaly (a charge may exist) is never offered, even under '
          'the D-074 server: nothing is sent and it stays in '
          'reconciliation', () async {
        final w = await _world();
        w.server.noChargeFree = true;
        await w.start();
        await w.toAnomaly(code);
        expect(providerCardMayBeFreed(w.attempt!), isFalse);
        final before = w.server.edgeBodies.length;
        await w.ctrl.freeOrder(w.id, _evidence());
        expect(w.server.edgeBodies.length, before);
        expect(w.server.edgeCount('free_order'), 0);
        expect(w.attempt!.phase, ProviderCardPhase.reconciliation);
        expect(w.server.freeEvidence, isEmpty);
        expect(w.row.chargeMayExist, isTrue);
      });
    }

    test('an out_of_contract anomaly under the D-074 server: '
        'proof, a fresh operator check, then ONE free_order; the server '
        'clears charge_may_exist and the order is unlocked', () async {
      final w = await _world();
      w.server.noChargeFree = true;
      await w.start();
      await w.toAnomaly('out_of_contract');
      expect(providerCardMayBeFreed(w.attempt!), isTrue);
      final before = w.server.edgeBodies.length;
      await w.ctrl.freeOrder(w.id, _evidence());
      final sent = w.server.edgeBodies.sublist(before);
      expect(sent.map((b) => b['action']), <String>['status', 'free_order']);
      expect(sent.first['source'], 'operator');
      expect(sent.last['confirmation_reference'], 'ZC-BO/2026-12-05:A1');
      expect(w.row.chargeMayExist, isFalse);
      expect(w.row.anomalyCode, 'out_of_contract', reason: 'kept as history');
      expect(w.server.freeEvidence, hasLength(1));
      expect(w.attempt!.server!.classification, 'freed');
      expect(w.attempt!.server!.state, 'unknown', reason: 'never a decline');
      expect(w.attempt!.phase, ProviderCardPhase.freed);
      expect(w.attempt!.isOpen, isFalse);
      expect(w.state.notes[w.id], isNull);
      expect(w.state.busy[w.id], isNull);
    });

    test('an out_of_contract anomaly under the merged server: offered, refused '
        'charge_may_exist, and nothing changes', () async {
      final w = await _world();
      await w.start();
      await w.toAnomaly('out_of_contract');
      final facts = w.attempt!.server;
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.server.edgeCount('free_order'), 1);
      expect(w.state.notes[w.id], ProviderCardNote.freeChargeMayExist);
      expect(w.attempt!.server, facts);
      expect(w.attempt!.phase, ProviderCardPhase.reconciliation);
      expect(w.row.chargeMayExist, isTrue);
      expect(w.server.freeEvidence, isEmpty);
    });

    for (final (label, arrange, note)
        in <(String, void Function(_World), ProviderCardNote)>[
          (
            'a stored provider fact contradicts "no charge"',
            (w) => w.row.providerFactContradicts = true,
            ProviderCardNote.freeChargeMayExist,
          ),
          (
            'the start window is still open',
            (w) => w.row.startWindowOver = false,
            ProviderCardNote.freeChargeMayExist,
          ),
          (
            'no lookup ran since the start window ended and the attempt '
                'left sent',
            (w) => w.row.lookedUpAfterWindow = false,
            ProviderCardNote.freeConfirmationRequired,
          ),
          (
            'another attempt already carries the reference (any case)',
            (w) => w.server.freeEvidence.add(<String, Object?>{
              'attempt_id': cardV4(7),
              'confirmation_source': 'provider_report',
              'confirmation_reference': 'zc-bo/2026-12-05:a1',
              'reason': 'earlier',
            }),
            ProviderCardNote.freeConfirmationRequired,
          ),
        ]) {
      test('D-074 refuses an out_of_contract free when $label: the note says '
          'so and nothing changes', () async {
        final w = await _world();
        w.server.noChargeFree = true;
        await w.start();
        await w.toAnomaly('out_of_contract');
        arrange(w);
        final evidenceBefore = w.server.freeEvidence.length;
        await w.ctrl.freeOrder(w.id, _evidence());
        expect(w.server.edgeCount('free_order'), 1);
        expect(w.state.notes[w.id], note);
        expect(w.attempt!.phase, ProviderCardPhase.reconciliation);
        expect(w.row.chargeMayExist, isTrue);
        expect(w.row.freed, isFalse);
        expect(w.server.freeEvidence.length, evidenceBefore);
      });
    }

    test('D-074 binds one reference to one attempt on the in-progress free '
        'too: a reference another attempt carries (any case) is refused '
        'confirmation_required, nothing changes, and a reference of its own '
        'then frees it', () async {
      final w = await _world();
      w.server.noChargeFree = true;
      await w.start();
      await w.toUnknown();
      w.server.freeEvidence.add(<String, Object?>{
        'attempt_id': cardV4(7),
        'confirmation_source': 'provider_report',
        'confirmation_reference': 'zc-bo/2026-12-05:a1',
        'reason': 'earlier',
      });
      final facts = w.attempt!.server;
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.server.edgeCount('free_order'), 1);
      expect(w.state.notes[w.id], ProviderCardNote.freeConfirmationRequired);
      expect(w.attempt!.server, facts);
      expect(w.attempt!.phase, ProviderCardPhase.waiting);
      expect(w.row.freed, isFalse);
      expect(w.server.freeEvidence, hasLength(1));
      await w.ctrl.freeOrder(
        w.id,
        ProviderCardFreeEvidence.tryCreate(
          source: ProviderCardFreeSource.providerBackOffice,
          reference: 'ZC-BO/2026-12-05:A2',
          reason: 'Provider back office shows no charge',
        )!,
      );
      expect(w.server.edgeCount('free_order'), 2);
      expect(w.row.freed, isTrue);
      expect(
        w.server.freeEvidence.last['confirmation_reference'],
        'ZC-BO/2026-12-05:A2',
      );
      expect(w.attempt!.phase, ProviderCardPhase.freed);
    });

    test(
      'the fresh check finds another anomaly code: no free_order is sent',
      () async {
        final w = await _world();
        w.server.noChargeFree = true;
        await w.start();
        await w.toAnomaly('out_of_contract');
        w.server.onEdge = (b) {
          if (b['action'] == 'status') w.row.anomalyCode = 'amount_mismatch';
        };
        await w.ctrl.freeOrder(w.id, _evidence());
        expect(w.server.edgeCount('free_order'), 0);
        expect(w.attempt!.server!.anomalyCode, 'amount_mismatch');
        expect(w.state.notes[w.id], ProviderCardNote.freeNotFreeable);
        expect(w.attempt!.phase, ProviderCardPhase.reconciliation);
      },
    );

    for (final (detail, note) in <(String, ProviderCardNote)>[
      ('confirmation_required', ProviderCardNote.freeConfirmationRequired),
      ('attempt_not_freeable', ProviderCardNote.freeNotFreeable),
      ('out_of_contract', ProviderCardNote.freeEvidenceRejected),
      ('charge_may_exist', ProviderCardNote.freeChargeMayExist),
    ]) {
      test('precondition_failed / $detail: the attempt is unchanged and the '
          'note says so', () async {
        final w = await _world();
        await w.start();
        await w.toUnknown();
        final facts = w.attempt!.server;
        w.server.nextFreeDetail = detail;
        await w.ctrl.freeOrder(w.id, _evidence());
        expect(w.state.notes[w.id], note);
        expect(w.attempt!.server, facts);
        expect(w.attempt!.phase, ProviderCardPhase.waiting);
      });
    }

    test('a 400 (the boundary\'s field rule) says the evidence was not '
        'accepted; a 403 is refused before processing', () async {
      final w = await _world();
      await w.start();
      await w.toUnknown();
      w.server.onEdge = (b) {
        if (b['action'] == 'free_order') {
          w.server.edgeScript.add((
            400,
            <String, Object?>{'ok': false, 'error': 'invalid_request'},
          ));
        }
      };
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.state.notes[w.id], ProviderCardNote.freeEvidenceRejected);
      w.server.onEdge = (b) {
        if (b['action'] == 'free_order') {
          w.server.edgeScript.add((
            403,
            <String, Object?>{'ok': false, 'error': 'origin_not_allowed'},
          ));
        }
      };
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.state.notes[w.id], ProviderCardNote.refusedBeforeProcessing);
      expect(w.attempt!.phase, ProviderCardPhase.waiting);
    });

    test(
      'an uncertain answer is never read as freed: freeNotConfirmed, the '
      'attempt unchanged; Check status then shows what the server did',
      () async {
        final w = await _world();
        await w.start();
        await w.toUnknown();
        w.server.onEdge = (b) {
          if (b['action'] == 'free_order') {
            // The server frees, the answer is lost.
            w.row.freed = true;
            w.server.edgeScript.add(
              const CardChargeTransportFailure.uncertain(
                CardChargeFailureReason.timeout,
              ),
            );
          }
        };
        await w.ctrl.freeOrder(w.id, _evidence());
        expect(w.state.notes[w.id], ProviderCardNote.freeNotConfirmed);
        expect(w.attempt!.phase, ProviderCardPhase.waiting);
        w.server.onEdge = null;
        await w.ctrl.checkStatus(w.id);
        expect(w.attempt!.phase, ProviderCardPhase.freed);
      },
    );

    test('a permission_denied answer is a manager note', () async {
      final w = await _world();
      await w.start();
      await w.toUnknown();
      w.server.onEdge = (b) {
        if (b['action'] == 'free_order') w.server.role = 'cashier';
      };
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.state.notes[w.id], ProviderCardNote.managerRequired);
      expect(w.attempt!.phase, ProviderCardPhase.waiting);
    });

    test('a later provider approval of a freed attempt is never shown as '
        'paid: it reads as reconciliation', () async {
      final w = await _world();
      await w.start();
      await w.toUnknown();
      await w.ctrl.freeOrder(w.id, _evidence());
      expect(w.attempt!.phase, ProviderCardPhase.freed);
      // The fake classifies an approved, freed, unrecorded attempt as the
      // server does once the recording is refused for the freed order.
      w.row.state = 'approved';
      w.server.edgeScript.add((
        200,
        <String, Object?>{
          ...w.server.envelope(w.row),
          'classification': 'orphan_approved',
          'recoverable': false,
          'resume_count': 0,
        },
      ));
      await w.ctrl.checkStatus(w.id);
      expect(w.attempt!.phase, ProviderCardPhase.reconciliation);
      expect(w.attempt!.payment, isNull);
    });
  });

  group('the card view', () {
    Future<_World> pump(WidgetTester tester, {String role = 'manager'}) async {
      late _World w;
      await tester.runAsync(() async {
        w = await _world(role: role);
        await w.start();
        await w.toUnknown();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: w.c,
          child: MaterialApp(
            localizationsDelegates: restoflowLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: ProviderCardPaymentView(
                attemptId: w.id,
                onTakeAnotherWay: () {},
                onRecorded: (_) {},
                onDone: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return w;
    }

    testWidgets('the free action, the dialog\'s checks and the freed state', (
      tester,
    ) async {
      final w = await pump(tester);
      expect(find.byKey(const Key('card-state-waiting')), findsOneWidget);
      final action = find.byKey(const Key('card-free-order-button'));
      expect(action, findsOneWidget);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-free-dialog')), findsOneWidget);
      FilledButton confirm() => tester.widget<FilledButton>(
        find.byKey(const Key('card-free-confirm')),
      );
      expect(confirm().onPressed, isNull, reason: 'nothing entered');
      await tester.tap(
        find.byKey(const Key('card-free-source-provider_report')),
      );
      await tester.enterText(
        find.byKey(const Key('card-free-reference')),
        'ZC 1',
      );
      await tester.enterText(
        find.byKey(const Key('card-free-reason')),
        'Provider report: no charge',
      );
      await tester.pump();
      expect(confirm().onPressed, isNull, reason: 'a space in the reference');
      expect(
        find.text('Not accepted. Check the allowed characters and the length.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('card-free-reference')),
        'ZC-RPT-77',
      );
      await tester.pump();
      expect(confirm().onPressed, isNotNull);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('card-free-confirm')));
        await tester.pump();
        for (
          var i = 0;
          i < 50 && w.attempt!.phase != ProviderCardPhase.freed;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(
        w.server.freeEvidence.single['confirmation_source'],
        'provider_report',
      );
      expect(
        w.server.freeEvidence.single['confirmation_reference'],
        'ZC-RPT-77',
      );
      expect(find.byKey(const Key('card-state-freed')), findsOneWidget);
      expect(find.byKey(const Key('card-free-order-button')), findsNothing);
      expect(find.byKey(const Key('card-other-method-button')), findsOneWidget);
    });

    testWidgets('reconciliation offers the free for an out_of_contract '
        'anomaly only (D-074)', (tester) async {
      final w = await pump(tester);
      await tester.runAsync(() async {
        w.server.noChargeFree = true;
        await w.toAnomaly('amount_mismatch');
      });
      await tester.pump();
      expect(
        find.byKey(const Key('card-state-reconciliation')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('card-free-order-button')), findsNothing);
      await tester.runAsync(() async {
        w.row.anomalyCode = 'out_of_contract';
        await w.ctrl.checkStatus(w.id);
      });
      await tester.pump();
      expect(
        find.byKey(const Key('card-state-reconciliation')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('card-free-order-button')), findsOneWidget);
    });

    testWidgets('cancel sends nothing', (tester) async {
      final w = await pump(tester);
      final before = w.server.edgeBodies.length;
      final action = find.byKey(const Key('card-free-order-button'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('card-free-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-free-dialog')), findsNothing);
      expect(w.server.edgeBodies.length, before);
      expect(find.byKey(const Key('card-state-waiting')), findsOneWidget);
    });
  });
}
