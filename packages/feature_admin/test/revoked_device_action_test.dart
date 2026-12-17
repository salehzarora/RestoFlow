import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_core/restoflow_core.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _Devices extends DemoAdminStore {
  _Devices() : super(scope: AdminScope.demo);

  bool offline = false;

  @override
  Future<AdminResult<List<AdminDevice>>> loadDevices() async {
    if (offline) return Failure(const AdminTransient());
    return Success([
      for (final status in DeviceLifecycleStatus.values)
        AdminDevice(
          id: status.name,
          label: 'Counter',
          deviceType: 'pos',
          branchLabel: 'Main',
          status: status,
        ),
      const AdminDevice(
        id: 'second',
        label: 'Counter',
        deviceType: 'kds',
        branchLabel: 'Main',
        status: DeviceLifecycleStatus.revoked,
      ),
    ]);
  }
}

Future<void> _openHistory(
  WidgetTester tester,
  _Devices store, {
  Widget Function(BuildContext, AdminDevice)? action,
}) async {
  tester.view.physicalSize = const Size(390, 4400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: adminFeatureOverrides(
        scope: AdminScope.demo,
        repository: store,
      ),
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: kSupportedLocales,
        localizationsDelegates: restoflowLocalizationsDelegates,
        home: Scaffold(body: AdminDevicesScreen(revokedActionBuilder: action)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byIcon(Icons.delete_outline), findsNothing);
  await tester.tap(find.byKey(const Key('revoked-devices-section')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('restaurant owner history has no actions by default', (
    tester,
  ) async {
    await _openHistory(tester, _Devices());
    for (final id in ['revoked', 'second']) {
      final tile = find.byKey(ValueKey(id));
      expect(tile, findsOneWidget);
      expect(
        find.descendant(
          of: tile,
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
        findsNothing,
      );
    }
  });

  testWidgets(
    'only fresh, revoked rows expose the optional per-device action',
    (tester) async {
      final store = _Devices();
      final selected = <String>[];
      await _openHistory(
        tester,
        store,
        action: (context, device) => TextButton.icon(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => selected.add(device.id),
          label: const Text('إزالة من أجهزة المطعم'),
        ),
      );
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
      for (final id in ['second', 'revoked']) {
        await tester.tap(
          find.descendant(
            of: find.byKey(ValueKey(id)),
            matching: find.byIcon(Icons.delete_outline),
          ),
        );
      }
      expect(selected, ['second', 'revoked']);

      store.offline = true;
      final context = tester.element(find.byType(AdminDevicesScreen));
      ProviderScope.containerOf(
        context,
        listen: false,
      ).invalidate(adminDevicesProvider);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('second')), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    },
  );
}
