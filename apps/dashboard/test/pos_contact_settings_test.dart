import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/online_orders/cashier_shift_ring_repository.dart';
import 'package:restoflow_dashboard/src/online_orders/pos_contact_settings.dart';
import 'package:restoflow_dashboard/src/online_orders/pos_contact_settings_repository.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

const _rev = 'a1230000-5000-4000-8000-123456789abc';
const _next = 'a1230000-5000-4000-8000-123456789def';
const _read = 'get_pos_contact_settings';
const _set = 'set_pos_contact_settings';
const _scope = {'p_org': 'org', 'p_restaurant': 'restaurant', 'p_branch': 'a'};
const _defaults = {
  'enabled': true,
  'language': 'ar',
  'contact_template': '',
  'ready_template': '',
  'dispatched_template': '',
};

class _Auth implements RingOwnerAuthentication {
  @override
  String? subject = 'owner';
}

class _Rpc implements SyncRpcTransport {
  final auth = _Auth();
  final calls = <(String, Map<String, dynamic>)>[];
  final response = <String, dynamic>{
    ..._defaults,
    'branch_id': 'a',
    'revision': null,
  };
  String? error;
  bool loseResponse = false;
  Completer<Object?>? hold;

  PosContactSettingsRepository repo([String branch = 'a']) =>
      PosContactSettingsRepository(
        transport: this,
        auth: auth,
        organizationId: 'org',
        restaurantId: 'restaurant',
        branchId: branch,
      );

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add((function, params));
    if (hold != null) return hold!.future;
    if (error != null) return {'ok': false, 'error': error};
    if (function == _set) {
      if (params['p_revision'] != response['revision'])
        return {'ok': false, 'error': 'stale'};
      response.addAll(params['p_config'] as Map<String, dynamic>);
      response['revision'] = response['revision'] == null ? _rev : _next;
      if (loseResponse)
        throw const SyncTransportException(SyncTransportErrorKind.transient);
    } else if (function != _read) {
      throw StateError('Unexpected call');
    }
    return Map.of(response);
  }
}

Finder _find(String name) => find.byKey(Key('pos-contact-$name'));

Future<void> _tap(WidgetTester tester, String name) async {
  await tester.ensureVisible(_find(name));
  await tester.pumpAndSettle();
  await tester.tap(_find(name));
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester,
  PosContactSettingsRepository repo, {
  String locale = 'en',
  double width = 1100,
  GlobalKey? key,
  bool initiallyExpanded = false,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      theme: restoflowLightBrandTheme(),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(
        body: ListView(
          children: [
            PosContactSettingsPanel(
              key: key,
              initiallyExpanded: initiallyExpanded,
              repository: repo,
              branchName: 'Example branch',
              restaurantName: 'Example Restaurant',
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
}

String _preview(WidgetTester tester) =>
    tester.widget<Text>(_find('preview')).data!;
bool _canSave(WidgetTester tester) =>
    tester.widget<FilledButton>(_find('save')).onPressed != null;

void main() {
  testWidgets('WhatsApp detail opens once and tracks unsaved text', (
    tester,
  ) async {
    final rpc = _Rpc(), key = GlobalKey();
    await _pump(
      tester,
      rpc.repo(),
      key: key,
      initiallyExpanded: true,
      locale: 'he',
    );
    await tester.pumpAndSettle();
    expect(rpc.calls.single.$1, _read);
    expect(PosContactSettingsPanel.hasPendingChanges(key), isFalse);
    expect(PosContactSettingsPanel.isBusy(key), isFalse);
    await tester.enterText(_find('field-contact'), 'Draft {order}');
    await tester.pump();
    expect(PosContactSettingsPanel.hasPendingChanges(key), isTrue);
    expect(rpc.calls, hasLength(1));
  });

  test(
    'owner and branch are pinned before access and across a delayed result',
    () async {
      final rpc = _Rpc();
      final repo = rpc.repo();
      final hold = rpc.hold = Completer<Object?>();
      final read = repo.read();
      rpc.auth.subject = 'other';
      hold.complete(rpc.response);
      await expectLater(read, throwsA(ContactSettingsFailure.unauthorized));
      await expectLater(
        repo.read(),
        throwsA(ContactSettingsFailure.unauthorized),
      );
      rpc.auth.subject = null;
      await expectLater(
        rpc.repo().read(),
        throwsA(ContactSettingsFailure.unauthorized),
      );
      expect(rpc.calls, hasLength(1));
      rpc.auth.subject = 'owner';
      rpc.hold = null;
      await expectLater(
        rpc.repo('b').read(),
        throwsA(ContactSettingsFailure.unauthorized),
      );
      rpc.error = 'unauthorized';
      await expectLater(
        repo.read(),
        throwsA(ContactSettingsFailure.unauthorized),
      );
    },
  );

  test(
    'malformed policies fail closed and cannot mark an edit saved',
    () async {
      for (final bad in [
        {'enabled': 0},
        {'language': 'fr'},
        {'contact_template': null},
        {'ready_template': '{other}'},
        {'dispatched_template': '🙂' * 501},
        {'revision': 'bad'},
      ]) {
        final rpc = _Rpc()..response.addAll(bad);
        await expectLater(
          rpc.repo().read(),
          throwsA(ContactSettingsFailure.unavailable),
        );
      }
      final rpc = _Rpc();
      final repo = rpc.repo();
      final original = await repo.read();
      final hold = rpc.hold = Completer<Object?>();
      final save = repo.save(original);
      hold.complete({...rpc.response, 'revision': _rev, 'enabled': false});
      await expectLater(save, throwsA(ContactSettingsFailure.unavailable));
    },
  );

  testWidgets(
    'lazy branch read, insert, preview, save, change language and reset per template',
    (tester) async {
      final rpc = _Rpc();
      await _pump(tester, rpc.repo());
      expect(rpc.calls, isEmpty);
      await _tap(tester, 'settings');
      expect(rpc.calls.single.$1, _read);
      expect(rpc.calls.single.$2, _scope);
      expect(_canSave(tester), isFalse);
      await _tap(tester, 'ready');
      await tester.enterText(_find('field-ready'), 'Ready {customer} ');
      await _tap(tester, 'insert-{order}');
      expect(_preview(tester), 'Ready نور #123');
      await _tap(tester, 'language-ar');
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(_preview(tester), 'Ready Noor #123');
      await _tap(tester, 'dispatched');
      expect(_preview(tester), contains('on its way'));
      await _tap(tester, 'enabled');
      await _tap(tester, 'save');
      expect(find.text('Branch settings saved'), findsOneWidget);
      expect(rpc.calls.last.$1, _set);
      expect(rpc.calls.last.$2, {
        ..._scope,
        'p_revision': null,
        'p_config': {
          ..._defaults,
          'enabled': false,
          'language': 'en',
          'ready_template': 'Ready {customer} {order}',
        },
      });
      await _tap(tester, 'ready');
      await _tap(tester, 'reset');
      expect(
        _preview(tester),
        contains('ready for pickup at Example Restaurant'),
      );
      await _tap(tester, 'save');
      expect(rpc.calls.last.$2['p_revision'], _rev);
      expect(rpc.response['ready_template'], '');
      expect(rpc.calls, hasLength(3));
    },
  );

  testWidgets(
    'invalid tokens, control characters and long input block every tab',
    (tester) async {
      final rpc = _Rpc();
      await _pump(tester, rpc.repo());
      await _tap(tester, 'settings');
      for (final text in ['{phone}', 'hi\u202E', '🙂' * 501]) {
        await tester.enterText(_find('field-contact'), text);
        await tester.pump();
        expect(_canSave(tester), isFalse);
        expect(_preview(tester), '—');
      }
      await _tap(tester, 'dispatched');
      expect(_canSave(tester), isFalse);
      await _tap(tester, 'contact');
      await tester.enterText(_find('field-contact'), '🙂' * 500);
      await tester.pump();
      expect(_canSave(tester), isTrue);
      expect(rpc.calls, hasLength(1));
    },
  );

  testWidgets(
    'conflicting edit requires explicit reload, lost response reconciles by read only',
    (tester) async {
      final rpc = _Rpc();
      await _pump(tester, rpc.repo());
      await _tap(tester, 'settings');
      await tester.enterText(_find('field-contact'), 'Unsaved message');
      await tester.pump();
      rpc.response.addAll({
        'revision': _rev,
        'contact_template': 'Another owner',
      });
      await _tap(tester, 'save');
      expect(_canSave(tester), isFalse);
      expect(_preview(tester), 'Unsaved message');
      await _tap(tester, 'reload');
      expect(_preview(tester), 'Another owner');
      await tester.enterText(_find('field-contact'), 'My new message');
      await tester.pump();
      rpc.loseResponse = true;
      await _tap(tester, 'save');
      expect(_canSave(tester), isFalse);
      expect(find.text('Check save'), findsOneWidget);
      await _tap(tester, 'reload');
      expect(_preview(tester), 'My new message');
      expect(find.text('Branch settings saved'), findsOneWidget);
      expect(rpc.calls.map((c) => c.$1), [_read, _set, _read, _set, _read]);
    },
  );

  testWidgets(
    'unavailable read can be retried, losing access clears the form',
    (tester) async {
      final rpc = _Rpc()..error = 'unavailable';
      await _pump(tester, rpc.repo());
      await _tap(tester, 'settings');
      expect(_find('field-contact'), findsNothing);
      expect(_find('save'), findsNothing);
      rpc.error = null;
      await _tap(tester, 'reload');
      await _tap(tester, 'enabled');
      rpc.error = 'unauthorized';
      await _tap(tester, 'save');
      expect(_find('field-contact'), findsNothing);
      expect(_find('preview'), findsNothing);
      expect(_find('save'), findsNothing);
      expect(rpc.calls.map((c) => c.$1), [_read, _read, _set]);
    },
  );

  testWidgets('a late save cannot replace the new branch settings', (
    tester,
  ) async {
    final rpc = _Rpc();
    await _pump(tester, rpc.repo());
    await _tap(tester, 'settings');
    await _tap(tester, 'enabled');
    final hold = rpc.hold = Completer<Object?>();
    await tester.tap(_find('save'));
    await tester.pump();
    expect(_canSave(tester), isFalse);
    final other = _Rpc()
      ..response.addAll({
        'branch_id': 'b',
        'contact_template': 'New branch',
        'revision': _rev,
      });
    await _pump(tester, other.repo('b'));
    await tester.pumpAndSettle();
    hold.complete({...rpc.response, 'enabled': false, 'revision': _next});
    await tester.pumpAndSettle();
    expect(_preview(tester), 'New branch');
    expect(other.calls.single.$2['p_branch'], 'b');
    expect(find.text('Branch settings saved'), findsNothing);
  });

  for (final lang in ['ar', 'he', 'en']) {
    testWidgets('narrow $lang editor and long sample fit', (tester) async {
      final rpc = _Rpc()..response['language'] = lang;
      await _pump(tester, rpc.repo(), locale: lang, width: 320);
      await _tap(tester, 'settings');
      expect(_preview(tester), contains('Example Restaurant'));
      await tester.enterText(_find('field-contact'), 'A' * 500);
      await tester.pumpAndSettle();
      expect(_preview(tester).length, 500);
      expect(tester.takeException(), isNull);
    });
  }
}
