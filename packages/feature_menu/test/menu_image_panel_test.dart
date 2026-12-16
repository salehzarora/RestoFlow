import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

/// The REAL image panel (menu/media sprint): pick -> validate -> preview ->
/// confirm uploads THEN persists (never a fake success), replace/remove, the
/// honest unavailable / unsupported-platform / demo states.

MenuItem _item({String? imagePath, String? branchId = demoBranchId}) =>
    MenuItem(
      id: 'item-1',
      organizationId: demoMenuScope.organizationId,
      restaurantId: demoMenuScope.restaurantId,
      branchId: branchId,
      menuCategoryId: 'cat-1',
      name: 'Espresso',
      description: null,
      basePriceMinor: 350,
      currencyCode: demoCurrencyCode,
      defaultStationId: 'coffee',
      displayOrder: 0,
      isActive: true,
      imagePath: imagePath,
    );

InMemoryMenuStore _store({String? imagePath, bool readOnly = false}) =>
    InMemoryMenuStore(
      categories: [
        MenuCategory(
          id: 'cat-1',
          organizationId: demoMenuScope.organizationId,
          restaurantId: demoMenuScope.restaurantId,
          branchId: null,
          name: 'Drinks',
          displayOrder: 0,
          isActive: true,
        ),
      ],
      items: [_item(imagePath: imagePath)],
      readOnly: readOnly,
    );

PickedMenuImage _png({int size = 16}) => PickedMenuImage(
  bytes: Uint8List.fromList(List<int>.filled(size, 7)),
  mimeType: 'image/png',
  fileName: 'photo.png',
);

/// A storage whose upload always fails (the panel must show a danger notice
/// and persist NOTHING).
class _ThrowingUploadStorage extends FakeMenuImageStorage {
  @override
  Future<MenuImageUpload> upload({
    required String objectKey,
    required List<int> bytes,
    required String mimeType,
  }) async {
    throw Exception('upload boom');
  }
}

class _PausedUpload extends FakeMenuImageStorage {
  final resume = Completer<void>();

  @override
  Future<MenuImageUpload> upload({
    required String objectKey,
    required List<int> bytes,
    required String mimeType,
  }) async {
    await resume.future;
    return super.upload(objectKey: objectKey, bytes: bytes, mimeType: mimeType);
  }
}

class _LostReply implements SyncRpcTransport {
  int calls = 0;

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls++;
    throw TimeoutException('response never arrived');
  }
}

Future<AppLocalizations> _pumpPanel(
  WidgetTester tester, {
  required InMemoryMenuStore store,
  MenuImageStorageConfig? config,
  PickedMenuImage? picked,
  bool pickerSupported = true,
  MenuItem? item,
  MenuWriter? writer,
  ValueChanged<bool>? onPendingChanged,
  ValueChanged<bool>? onBusyChanged,
}) async {
  late AppLocalizations l10n;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...menuFeatureOverrides(
          scope: demoMenuScope,
          readSource: store,
          writer: writer ?? store,
          imageStorage: config,
        ),
        menuImagePickerSupportedProvider.overrideWithValue(pickerSupported),
        menuImageFilePickerProvider.overrideWithValue(() async => picked),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              l10n = AppLocalizations.of(context);
              return SingleChildScrollView(
                child: MenuImagePanel(
                  item: item ?? _item(),
                  onPendingChanged: onPendingChanged,
                  onBusyChanged: onBusyChanged,
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return l10n;
}

Future<MenuItem> _storedItem(InMemoryMenuStore store) async =>
    (await store.load(demoMenuScope)).items.single;

void main() {
  const existing =
      'demo-org/demo-restaurant/demo-branch/menu_item/item-1/'
      '00000000-0000-0000-0000-000000000001.png';
  testWidgets('changing branch drops a private, unsaved preview', (
    tester,
  ) async {
    final storage = FakeMenuImageStorage();
    final store = _store();
    final config = MenuImageStorageConfig(storage: storage);
    await _pumpPanel(tester, store: store, config: config, picked: _png());
    await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('menu-image-preview-note')),
      findsOneWidget,
    );
    await _pumpPanel(
      tester,
      store: store,
      config: config,
      item: _item(branchId: 'other'),
    );
    expect(find.byKey(const ValueKey('menu-image-preview-note')), findsNothing);
    expect(storage.uploads, isEmpty);
  });

  testWidgets(
    'an upload keeps edits and station changes made while it was pending',
    (tester) async {
      final storage = _PausedUpload();
      final store = _store(imagePath: existing);
      final busy = <bool>[], pending = <bool>[];
      await _pumpPanel(
        tester,
        store: store,
        config: MenuImageStorageConfig(storage: storage),
        item: _item(imagePath: existing),
        picked: _png(),
        onBusyChanged: busy.add,
        onPendingChanged: pending.add,
      );
      await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Replacing the original'), findsOneWidget);
      expect(pending.last, isTrue);
      expect(busy.last, isFalse);
      await tester.tap(find.byKey(const ValueKey('menu-image-save')));
      await tester.pump();
      expect(busy.last, isTrue);
      const attributes = {
        'future_key': [1, 2],
      };
      await store.upsertItem(
        scope: demoMenuScope,
        id: 'item-1',
        menuCategoryId: 'cat-1',
        name: 'Large espresso',
        description: 'A new recipe',
        basePriceMinor: 675,
        currencyCode: demoCurrencyCode,
        defaultStationId: 'bar-2',
        imagePath: existing,
        isActive: false,
        displayOrder: 8,
        attributes: attributes,
        itemType: 'drink',
        tags: const ['popular'],
        sku: 'new-code',
        prepMinutes: 2,
        kitchenNote: 'Serve warm',
      );
      storage.resume.complete();
      await tester.pumpAndSettle();
      final saved = await _storedItem(store);
      expect(saved.imagePath, storage.uploads.single.objectKey);
      expect(saved.name, 'Large espresso');
      expect(saved.description, 'A new recipe');
      expect(saved.basePriceMinor, 675);
      expect(saved.defaultStationId, 'bar-2');
      expect(saved.isActive, isFalse);
      expect(saved.displayOrder, 8);
      expect(saved.attributes, attributes);
      expect(saved.itemType, 'drink');
      expect(saved.tags, ['popular']);
      expect(saved.sku, 'new-code');
      expect(saved.prepMinutes, 2);
      expect(saved.kitchenNote, 'Serve warm');
      expect(storage.removals, [existing]);
      expect(busy.last, isFalse);
      expect(pending.last, isFalse);
    },
  );

  testWidgets('a newer image blocks replacement and removal of a stale one', (
    tester,
  ) async {
    final store = _store(imagePath: 'another-photo');
    final storage = FakeMenuImageStorage();
    await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      item: _item(imagePath: existing),
      picked: _png(),
    );
    for (final action in [
      'pick',
      'save',
      'cancel',
      'remove',
      'remove-confirm',
    ]) {
      await tester.tap(find.byKey(ValueKey('menu-image-$action')));
      await tester.pumpAndSettle();
    }
    expect((await _storedItem(store)).imagePath, 'another-photo');
    expect(storage.removals, [storage.uploads.single.objectKey]);
    expect(
      find.textContaining('Could not verify the current item'),
      findsOneWidget,
    );
  });

  testWidgets(
    'lost write response keeps both original and candidate, no blind retry',
    (tester) async {
      final transport = _LostReply();
      final storage = FakeMenuImageStorage();
      await _pumpPanel(
        tester,
        store: _store(imagePath: existing),
        writer: RpcMenuWriter(transport),
        config: MenuImageStorageConfig(storage: storage),
        item: _item(imagePath: existing),
        picked: _png(),
      );
      for (final action in ['pick', 'save']) {
        await tester.tap(find.byKey(ValueKey('menu-image-$action')));
        await tester.pumpAndSettle();
      }
      expect(transport.calls, 1);
      expect(storage.uploads, hasLength(1));
      expect(storage.removals, isEmpty);
      expect(
        find.textContaining('Could not confirm the change'),
        findsOneWidget,
      );
    },
  );

  test(
    'a stale editor cannot overwrite a new price, a different scope or a removed item',
    () async {
      final store = _store();
      final container = ProviderContainer(
        overrides: menuFeatureOverrides(
          scope: demoMenuScope,
          readSource: store,
          writer: store,
        ),
      );
      addTearDown(container.dispose);
      final controller = container.read(menuWriteControllerProvider);
      Future<MenuWriteOutcome> edit(MenuItem item) => controller.upsertItem(
        id: item.id,
        expectedItem: item,
        menuCategoryId: item.menuCategoryId,
        name: 'Edited',
        basePriceMinor: item.basePriceMinor,
        currencyCode: item.currencyCode,
      );
      for (final branch in [null, 'other']) {
        expect((await edit(_item(branchId: branch))).isSuccess, isFalse);
      }
      await store.upsertItem(
        scope: demoMenuScope,
        id: 'item-1',
        menuCategoryId: 'cat-1',
        name: 'Espresso',
        basePriceMinor: 500,
        currencyCode: demoCurrencyCode,
        defaultStationId: 'other',
        imagePath: 'new.png',
        sku: 'new-code',
      );
      expect((await edit(_item())).isSuccess, isFalse);
      final current = await _storedItem(store);
      expect(current.basePriceMinor, 500);
      expect((await edit(current)).isSuccess, isTrue);
      final after = await _storedItem(store);
      expect(after.defaultStationId, 'other');
      expect(after.imagePath, 'new.png');
      expect(after.sku, 'new-code');
      await store.softDelete(
        organizationId: demoOrganizationId,
        entity: MenuEntityType.item,
        id: after.id,
      );
      expect((await edit(after)).isSuccess, isFalse);
    },
  );

  testWidgets('pick -> preview -> save uploads to the RF-110 key and persists '
      'image_path', (tester) async {
    final store = _store();
    final storage = FakeMenuImageStorage();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      picked: _png(),
    );

    // Idle: a pick affordance, no image yet.
    expect(find.byKey(const ValueKey('menu-image-pick')), findsOneWidget);
    expect(find.text(l10n.menuImagePickAction), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
    await tester.pumpAndSettle();

    // Local preview + explicit confirm — nothing uploaded yet.
    expect(find.byKey(const ValueKey('menu-image-save')), findsOneWidget);
    expect(storage.uploads, isEmpty);

    await tester.tap(find.byKey(const ValueKey('menu-image-save')));
    await tester.pumpAndSettle();

    // Uploaded to a buildMenuImageObjectKey path...
    expect(storage.uploads, hasLength(1));
    final key = storage.uploads.single.objectKey;
    expect(
      key,
      startsWith(
        '${demoMenuScope.organizationId}/${demoMenuScope.restaurantId}/'
        '${demoMenuScope.branchId}/menu_item/item-1/',
      ),
    );
    expect(key, endsWith('.png'));
    // ...and the pointer was persisted through the item upsert.
    expect((await _storedItem(store)).imagePath, key);
  });

  testWidgets('a disallowed MIME type shows the localized error and uploads '
      'nothing', (tester) async {
    final store = _store();
    final storage = FakeMenuImageStorage();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      picked: PickedMenuImage(
        bytes: Uint8List.fromList(const [1, 2, 3]),
        mimeType: 'image/gif',
        fileName: 'anim.gif',
      ),
    );

    await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.menuImageInvalidType), findsOneWidget);
    expect(find.byKey(const ValueKey('menu-image-save')), findsNothing);
    expect(storage.uploads, isEmpty);
  });

  testWidgets('an over-limit image shows the localized error and uploads '
      'nothing', (tester) async {
    final store = _store();
    final storage = FakeMenuImageStorage();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      picked: _png(size: kMaxMenuImageBytes + 1),
    );

    await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.menuImageTooLarge), findsOneWidget);
    expect(storage.uploads, isEmpty);
  });

  testWidgets('a failed upload shows a danger notice and persists NOTHING '
      '(no fake success)', (tester) async {
    final store = _store();
    final storage = _ThrowingUploadStorage();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      picked: _png(),
    );

    await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu-image-save')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.menuImageUploadFailed), findsOneWidget);
    expect((await _storedItem(store)).imagePath, isNull);
  });

  testWidgets('a denied persist shows the write failure and cleans up the '
      'fresh blob', (tester) async {
    final store = _store(readOnly: true); // server-mirrored permission_denied
    final storage = FakeMenuImageStorage();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      picked: _png(),
    );

    await tester.tap(find.byKey(const ValueKey('menu-image-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu-image-save')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.menuWritePermissionDenied), findsOneWidget);
    // The blob went up but the pointer write was denied — best-effort cleanup.
    expect(storage.uploads, hasLength(1));
    expect(storage.removals, [storage.uploads.single.objectKey]);
  });

  testWidgets('remove persists a null pointer and best-effort deletes the '
      'blob', (tester) async {
    final store = _store(imagePath: existing);
    final storage = FakeMenuImageStorage();
    await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: storage),
      item: _item(imagePath: existing),
    );

    // An existing image offers replace + remove.
    expect(find.byKey(const ValueKey('menu-image-remove')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('menu-image-remove')));
    await tester.pumpAndSettle();
    expect((await _storedItem(store)).imagePath, existing);
    expect(storage.removals, isEmpty);
    await tester.tap(find.byKey(const ValueKey('menu-image-remove-confirm')));
    await tester.pumpAndSettle();

    expect((await _storedItem(store)).imagePath, isNull);
    expect((await _storedItem(store)).defaultStationId, 'coffee');
    expect(storage.removals, [existing]);
  });

  testWidgets('no wired storage renders the honest not-connected state', (
    tester,
  ) async {
    final store = _store();
    final l10n = await _pumpPanel(tester, store: store);

    expect(find.text(l10n.menuImageDeferredTitle), findsOneWidget);
    expect(find.byKey(const ValueKey('menu-image-pick')), findsNothing);
  });

  testWidgets('an unsupported platform shows the honest note instead of a '
      'pick button', (tester) async {
    final store = _store();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(storage: FakeMenuImageStorage()),
      pickerSupported: false,
    );

    expect(find.text(l10n.menuImageUnsupportedPlatform), findsOneWidget);
    expect(find.byKey(const ValueKey('menu-image-pick')), findsNothing);
  });

  testWidgets('the demo surface is labelled "not uploaded to a server"', (
    tester,
  ) async {
    final store = _store();
    final l10n = await _pumpPanel(
      tester,
      store: store,
      config: MenuImageStorageConfig(
        storage: FakeMenuImageStorage(),
        isDemo: true,
      ),
    );

    expect(find.text(l10n.menuImageDemoNote), findsOneWidget);
  });
}
