import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_editor.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_gateway.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_processor.dart';

final pixels = Uint8List.fromList([1, 2, 3]);
MenuItem item(
  String? path, {
  String id = 'item',
  String org = 'org',
  String restaurant = 'restaurant',
  String? branch,
}) => MenuItem(
  id: id,
  organizationId: org,
  restaurantId: restaurant,
  branchId: branch,
  menuCategoryId: 'category',
  name: 'Burger',
  description: null,
  basePriceMinor: 100,
  currencyCode: 'ILS',
  defaultStationId: null,
  displayOrder: 0,
  isActive: true,
  imagePath: path,
);

class Gateway implements ProductCutoutGateway {
  int loads = 0;
  bool failLoad = false;
  Uint8List sourceBytes = pixels;
  ProductCutoutCandidate? savedCutout;
  Map<String, Object?> snapshot = {'object_id': 'source-A', 'version': 1};
  int selectionVersion = 0;
  Completer<ProductCutoutPublishResult>? pendingPublish;
  final requests =
      <
        ({
          String id,
          Uint8List? candidate,
          ProductCutoutOriginal original,
          MenuItem item,
        })
      >[];
  ProductCutoutPublishStatus status = ProductCutoutPublishStatus.published;
  final detailRequests = <String>[];
  Completer<ProductCutoutPublishResult>? pendingDetail;
  @override
  Future<ProductCutoutPublishResult> prepareDetailOriginal({
    required MenuItem item,
    required ProductCutoutOriginal original,
    required String requestId,
  }) async {
    detailRequests.add(requestId);
    return pendingDetail?.future ?? ProductCutoutPublishResult(status);
  }

  @override
  Future<ProductCutoutOriginal> loadOriginal(
    MenuItem item, {
    bool includeSelectedCutout = false,
  }) async {
    loads++;
    if (failLoad) throw StateError('load failed');
    return ProductCutoutOriginal(
      bytes: sourceBytes,
      mimeType: 'image/png',
      sourceKey: item.imagePath!,
      selectedDerivativeId: savedCutout == null ? null : 'published',
      selectedCutout: includeSelectedCutout ? savedCutout : null,
      sourceGeneration: jsonEncode({
        'source_snapshot': snapshot,
        'selection_version': selectionVersion,
      }),
    );
  }

  @override
  Future<ProductCutoutPublishResult> publish({
    required MenuItem item,
    required ProductCutoutOriginal original,
    required String requestId,
    Uint8List? candidateBytes,
    String? candidateMimeType,
  }) async {
    requests.add((
      id: requestId,
      candidate: candidateBytes,
      original: original,
      item: item,
    ));
    return pendingPublish?.future ?? ProductCutoutPublishResult(status);
  }
}

class Processor implements ProductCutoutProcessor {
  bool fail = false, transparent = false, unsupported = false;
  Uint8List resultBytes = pixels;
  Completer<ProductCutoutCandidate>? pending;
  Completer<ProductCutoutCandidate?>? pendingEdit;
  Uint8List? editedBytes;
  final edits = <({Uint8List original, Uint8List base, String locale})>[];
  int cancels = 0, runs = 0;
  @override
  Future<ProductCutoutCandidate> process(
    Uint8List bytes,
    String mimeType, {
    void Function(String)? onProgress,
  }) async {
    runs++;
    if (unsupported) {
      onProgress?.call('unavailable-device');
      throw StateError('fixed capability refusal');
    }
    if (fail) throw StateError('bad');
    if (pending != null) return pending!.future;
    return ProductCutoutCandidate(
      bytes: resultBytes,
      mimeType: 'image/png',
      width: 1,
      height: 1,
      alreadyTransparent: transparent,
    );
  }

  @override
  Future<ProductCutoutCandidate?> edit(
    Uint8List original,
    ProductCutoutCandidate candidate,
    String languageCode,
  ) async {
    edits.add((
      original: original,
      base: candidate.bytes,
      locale: languageCode,
    ));
    if (pendingEdit != null) return pendingEdit!.future;
    final bytes = editedBytes;
    if (bytes == null) return null;
    return ProductCutoutCandidate(
      bytes: bytes,
      mimeType: 'image/png',
      width: candidate.width,
      height: candidate.height,
      isEdited: true,
    );
  }

  @override
  void cancel() {
    cancels++;
  }
}

Future<void> mount(
  WidgetTester tester,
  Gateway gateway,
  Processor processor, {
  String? path = 'original',
  bool removalEnabled = true,
  String id = 'item',
  String org = 'org',
  String restaurant = 'restaurant',
  String? branch,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProductCutoutEditor(
            key: const ValueKey('editor'),
            item: item(
              path,
              id: id,
              org: org,
              restaurant: restaurant,
              branch: branch,
            ),
            gateway: gateway,
            processor: processor,
            removalEnabled: removalEnabled,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Prepare reopens the saved cutout and edits continue from its pixels',
    (tester) async {
      final saved = Uint8List.fromList([9, 8, 7]);
      final gateway = Gateway()
        ..savedCutout = ProductCutoutCandidate(
          bytes: saved,
          mimeType: 'image/png',
          width: 1,
          height: 1,
        );
      final processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-load-original');
      expect(find.byKey(const Key('product-cutout-edit')), findsNothing);
      await tap(tester, 'product-cutout-prepare');
      expect(processor.runs, 0);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true},
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('product-cutout-publish')),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, 'product-cutout-edit');
      expect(processor.edits.single.base, same(saved));
      expect(processor.edits.single.original, same(pixels));
      expect(gateway.requests, isEmpty);
    },
  );

  testWidgets(
    'applying a guided edit selects the PNG and keeps it local until explicit publication',
    (tester) async {
      final gateway = Gateway();
      final processor = Processor()..transparent = true;
      await mount(tester, gateway, processor);
      expect(find.byKey(const Key('product-cutout-edit')), findsNothing);
      await tap(tester, 'product-cutout-prepare');
      processor.editedBytes = Uint8List.fromList([7, 8, 9]);
      await tap(tester, 'product-cutout-edit');
      expect(processor.edits.single, (
        original: pixels,
        base: pixels,
        locale: 'en',
      ));
      final selection = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(selection.selected, {true});
      expect(selection.segments.last.enabled, isTrue);
      expect(gateway.requests, isEmpty);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.original.bytes, pixels);
      expect(gateway.requests.single.candidate, processor.editedBytes);
      expect(gateway.detailRequests, isEmpty);
    },
  );

  testWidgets(
    'edits protect uncertain retries and re-enable a newly edited selection',
    (tester) async {
      final gateway = Gateway()..status = ProductCutoutPublishStatus.uncertain;
      final processor = Processor()
        ..resultBytes = Uint8List.fromList([4, 5, 6]);
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      final first = find.text('Remove background').last;
      await tester.ensureVisible(first);
      await tester.tap(first);
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-publish');
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('product-cutout-edit')),
            )
            .onPressed,
        isNull,
      );
      gateway.status = ProductCutoutPublishStatus.published;
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests[1].id, gateway.requests.first.id);
      expect(gateway.requests[1].candidate, processor.resultBytes);
      await tap(tester, 'product-cutout-edit'); // cancel
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('product-cutout-publish')),
            )
            .onPressed,
        isNull,
      );
      processor.editedBytes = Uint8List.fromList([7, 8, 9]);
      await tap(tester, 'product-cutout-edit');
      expect(processor.edits.last.base, processor.resultBytes);
      await tap(tester, 'product-cutout-edit');
      expect(processor.edits.last.base, processor.editedBytes);
      final edited = find.text('Edited cutout').last;
      await tester.ensureVisible(edited);
      await tester.tap(edited);
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.last.id, isNot(gateway.requests[1].id));
      expect(gateway.requests.last.candidate, processor.editedBytes);
    },
  );

  testWidgets(
    'switching restaurants cancels a pending guided edit and discards its result',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      final pending = Completer<ProductCutoutCandidate?>();
      processor.pendingEdit = pending;
      final edit = find.byKey(const Key('product-cutout-edit'));
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pump();
      await mount(tester, gateway, processor, restaurant: 'restaurant-two');
      expect(processor.cancels, 1);
      pending.complete(
        ProductCutoutCandidate(
          bytes: pixels,
          mimeType: 'image/png',
          width: 1,
          height: 1,
          isEdited: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edited cutout'), findsNothing);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.item.restaurantId, 'restaurant-two');
      expect(gateway.requests.single.candidate, isNull);
    },
  );

  testWidgets(
    'detail publication is explicit, preserves selection and never starts removal',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      expect(gateway.detailRequests, isEmpty);
      await tap(tester, 'product-cutout-load-original');
      expect(gateway.detailRequests, isEmpty);
      await tap(tester, 'product-detail-publish-original');
      expect(gateway.detailRequests, hasLength(1));
      expect(gateway.requests, isEmpty);
      expect(gateway.selectionVersion, 0);
      expect(processor.runs, 0);
      expect(find.text('Original for details published.'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('product-detail-publish-original')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'uncertain detail retries the same id and blocks a different selection',
    (tester) async {
      final gateway = Gateway()..status = ProductCutoutPublishStatus.uncertain;
      final processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-load-original');
      await tap(tester, 'product-detail-publish-original');
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('product-cutout-publish')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('product-cutout-load-original')),
            )
            .onPressed,
        isNull,
      );
      gateway.status = ProductCutoutPublishStatus.published;
      await tap(tester, 'product-detail-publish-original');
      expect(gateway.detailRequests, hasLength(2));
      expect(gateway.detailRequests.toSet(), hasLength(1));
      expect(gateway.requests, isEmpty);
    },
  );

  testWidgets(
    'confirmed unchanged choice cannot publish duplicate derivatives',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-load-original');
      final publish = tester
          .widget<FilledButton>(find.byKey(const Key('product-cutout-publish')))
          .onPressed!;
      gateway.selectionVersion = 1;
      publish();
      publish();
      await tester.pumpAndSettle();
      expect(gateway.requests, hasLength(1));
      publish();
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-load-original');
      expect(gateway.requests, hasLength(1));
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('product-cutout-publish')),
            )
            .onPressed,
        isNull,
      );
      // A newer authoritative selection version is a different explicit write.
      gateway.selectionVersion = 2;
      await tap(tester, 'product-cutout-load-original');
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests, hasLength(2));
      expect(processor.runs, 0);
    },
  );
  testWidgets('repeated prepare intent starts only one pending job', (
    tester,
  ) async {
    final gateway = Gateway(),
        processor = Processor()..pending = Completer<ProductCutoutCandidate>();
    await mount(tester, gateway, processor);
    final button = find.byKey(const Key('product-cutout-prepare'));
    final start = tester.widget<OutlinedButton>(button).onPressed!;
    start();
    start();
    await tester.pump();
    await tester.pump();
    expect(gateway.loads, 1);
    expect(processor.runs, 1);
    expect(gateway.requests, isEmpty);
    await tester.ensureVisible(find.byKey(const Key('product-cutout-cancel')));
    await tester.tap(find.byKey(const Key('product-cutout-cancel')));
    await tester.pumpAndSettle();
    processor.pending!.complete(
      ProductCutoutCandidate(
        bytes: pixels,
        mimeType: 'image/png',
        width: 1,
        height: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(processor.cancels, 1);
  });
  testWidgets('opening and reviewing Original never starts processing', (
    tester,
  ) async {
    final gateway = Gateway(), processor = Processor();
    await mount(tester, gateway, processor);
    expect(gateway.loads, 0);
    expect(processor.runs, 0);
    await tap(tester, 'product-cutout-load-original');
    expect(gateway.loads, 1);
    expect(processor.runs, 0);
    expect(gateway.requests, isEmpty);
    expect(
      tester
          .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
          .selected,
      {false},
    );
    await tap(tester, 'product-cutout-publish');
    expect(gateway.requests.single.candidate, isNull);
    expect(processor.runs, 0);
  });
  testWidgets(
    'unchanged prepared candidate is reused after source revalidation',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      await tap(tester, 'product-cutout-prepare');
      await tap(tester, 'product-cutout-load-original');
      expect(gateway.loads, 3);
      expect(processor.runs, 1);
      expect(gateway.requests, isEmpty);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {false},
      );
      gateway.snapshot = {'object_id': 'source-B', 'version': 2};
      await tap(tester, 'product-cutout-load-original');
      expect(processor.runs, 1);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .segments
            .last
            .enabled,
        isFalse,
      );
      await tap(tester, 'product-cutout-prepare');
      expect(processor.runs, 2);
    },
  );
  for (final change in [
    'item',
    'organization',
    'restaurant',
    'branch',
    'source',
  ]) {
    testWidgets(
      '$change change discards late candidate without automatic processing',
      (tester) async {
        final gateway = Gateway(),
            processor = Processor()
              ..pending = Completer<ProductCutoutCandidate>();
        await mount(tester, gateway, processor);
        await tester.ensureVisible(
          find.byKey(const Key('product-cutout-prepare')),
        );
        await tester.tap(find.byKey(const Key('product-cutout-prepare')));
        await tester.pump();
        await tester.pump();
        expect(processor.runs, 1);
        await mount(
          tester,
          gateway,
          processor,
          id: change == 'item' ? 'item-B' : 'item',
          org: change == 'organization' ? 'org-B' : 'org',
          restaurant: change == 'restaurant' ? 'restaurant-B' : 'restaurant',
          branch: change == 'branch' ? 'branch-B' : null,
          path: change == 'source' ? 'original-B' : 'original',
        );
        expect(processor.cancels, 1);
        expect(processor.runs, 1);
        processor.pending!.complete(
          ProductCutoutCandidate(
            bytes: pixels,
            mimeType: 'image/png',
            width: 1,
            height: 1,
          ),
        );
        await tester.pumpAndSettle();
        final selection = tester.widget<SegmentedButton<bool>>(
          find.byType(SegmentedButton<bool>),
        );
        expect(selection.selected, {false});
        expect(selection.segments.last.enabled, isFalse);
        await tap(tester, 'product-cutout-publish');
        expect(gateway.requests.single.candidate, isNull);
        expect(
          gateway.requests.single.item.id,
          change == 'item' ? 'item-B' : 'item',
        );
        expect(
          gateway.requests.single.item.organizationId,
          change == 'organization' ? 'org-B' : 'org',
        );
        expect(processor.runs, 1);
      },
    );
  }
  testWidgets(
    'uncertain candidate publication locks preparation and retries identical bytes and identity',
    (tester) async {
      final gateway = Gateway()..status = ProductCutoutPublishStatus.uncertain,
          processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      await tester.tap(find.text('Remove background').last);
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-publish');
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('product-cutout-prepare')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('product-cutout-load-original')),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests[0].id, gateway.requests[1].id);
      expect(
        gateway.requests[0].candidate,
        same(gateway.requests[1].candidate),
      );
      expect(processor.runs, 1);
    },
  );
  testWidgets(
    'stale publication invalidates review without automatically preparing again',
    (tester) async {
      final gateway = Gateway()
            ..status = ProductCutoutPublishStatus.staleSource,
          processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      await tester.tap(find.text('Remove background').last);
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-publish');
      expect(find.byKey(const Key('product-cutout-publish')), findsNothing);
      expect(processor.runs, 1);
      await tap(tester, 'product-cutout-load-original');
      expect(processor.runs, 1);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .segments
            .last
            .enabled,
        isFalse,
      );
    },
  );
  test('non-web processor reports a fixed unsupported-device stage', () async {
    final stages = <String>[];
    await expectLater(
      createProductCutoutProcessor().process(
        pixels,
        'image/png',
        onProgress: stages.add,
      ),
      throwsStateError,
    );
    expect(stages, ['unavailable-device']);
  });
  testWidgets(
    'default original-load failure remains retryable without inference or publication',
    (tester) async {
      final gateway = Gateway()..failLoad = true;
      final processor = Processor();
      await mount(tester, gateway, processor, removalEnabled: false);
      await tap(tester, 'product-cutout-load-original');
      expect(
        find.textContaining('original photo could not be loaded'),
        findsOneWidget,
      );
      expect(processor.runs, 0);
      expect(gateway.requests, isEmpty);
      expect(find.byKey(const Key('product-cutout-publish')), findsNothing);
      gateway.failLoad = false;
      await tap(tester, 'product-cutout-load-original');
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, isNull);
      expect(processor.runs, 0);
    },
  );
  testWidgets(
    'capability-disabled build loads and publishes Original without inference',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      // Use the actual constructor default, not the test helper's review opt-in.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductCutoutEditor(
                item: item('original'),
                gateway: gateway,
                processor: processor,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Optional background removal is unavailable'),
        findsOneWidget,
      );
      expect(find.text('Load Original photo'), findsOneWidget);
      expect(find.byKey(const Key('product-cutout-prepare')), findsNothing);
      await tap(tester, 'product-cutout-load-original');
      expect(processor.runs, 0);
      expect(gateway.requests, isEmpty);
      final selection = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(selection.selected, {false});
      expect(selection.segments.last.enabled, isFalse);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, isNull);
      expect(gateway.requests.single.original.bytes, pixels);
    },
  );
  testWidgets(
    'disabled removal keeps a newly uploaded Original without automatic publication',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(
        tester,
        gateway,
        processor,
        path: null,
        removalEnabled: false,
      );
      await mount(
        tester,
        gateway,
        processor,
        path: 'new-original',
        removalEnabled: false,
      );
      expect(processor.runs, 0);
      expect(gateway.loads, 1);
      expect(gateway.requests, isEmpty);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.original.sourceKey, 'new-original');
      expect(gateway.requests.single.original.bytes, pixels);
      expect(gateway.requests.single.candidate, isNull);
    },
  );
  testWidgets(
    'disabling review clears a selected candidate and discards late inference',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      await tester.tap(find.text('Remove background').last);
      await tester.pumpAndSettle();
      await mount(tester, gateway, processor, removalEnabled: false);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, isNull);
      await mount(tester, gateway, processor);
      processor.pending = Completer<ProductCutoutCandidate>();
      await tester.ensureVisible(
        find.byKey(const Key('product-cutout-prepare')),
      );
      await tester.tap(find.byKey(const Key('product-cutout-prepare')));
      await tester.pump();
      await mount(tester, gateway, processor, removalEnabled: false);
      expect(processor.cancels, 1);
      processor.pending!.complete(
        ProductCutoutCandidate(
          bytes: pixels,
          mimeType: 'image/png',
          width: 1,
          height: 1,
        ),
      );
      await tester.pumpAndSettle();
      final selection = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(selection.selected, {false});
      expect(selection.segments.last.enabled, isFalse);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.last.candidate, isNull);
    },
  );
  testWidgets(
    'unsupported device explains fallback and retains explicit Original publication',
    (tester) async {
      final gateway = Gateway(), processor = Processor()..unsupported = true;
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      expect(
        find.textContaining('not supported on this device'),
        findsOneWidget,
      );
      expect(gateway.requests, isEmpty);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .segments
            .last
            .enabled,
        isFalse,
      );
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, isNull);
      expect(gateway.requests.single.original.bytes, pixels);
    },
  );
  for (final change in ['snapshot and bytes', 'snapshot only', 'bytes only']) {
    testWidgets('same-key overwrite ($change) invalidates the old candidate', (
      tester,
    ) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      await tester.tap(find.text('Remove background').last);
      await tester.pumpAndSettle();
      if (change != 'bytes only')
        gateway.snapshot = {'object_id': 'source-B', 'version': 2};
      if (change != 'snapshot only')
        gateway.sourceBytes = Uint8List.fromList([4, 5, 6]);
      gateway.selectionVersion = 1;
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, pixels);
      expect(
        find.text('The original changed. Prepare a new preview.'),
        findsOneWidget,
      );
      final selection = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(selection.selected, {false});
      expect(selection.segments.last.enabled, isFalse);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.last.candidate, isNull);
      expect(gateway.requests.last.original.bytes, gateway.sourceBytes);
      await tap(tester, 'product-cutout-prepare');
      expect(processor.runs, 2);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {false},
      );
    });
  }
  testWidgets(
    'selection-only refresh retains candidate with the fresh selection proof',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      await tester.tap(find.text('Remove background').last);
      await tester.pumpAndSettle();
      gateway.selectionVersion = 1;
      // Map order is not source identity either.
      gateway.snapshot = {'version': 1, 'object_id': 'source-A'};
      await tap(tester, 'product-cutout-publish');
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {true},
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('product-cutout-publish')),
            )
            .onPressed,
        isNull,
      );
      expect(gateway.requests, hasLength(1));
      await tester.tap(find.text('Original').last);
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.last.candidate, isNull);
      expect(
        jsonDecode(
          gateway.requests.last.original.sourceGeneration,
        )['selection_version'],
        1,
      );
      expect(processor.runs, 1);
    },
  );
  testWidgets('delayed publication cannot replace the state of a new source', (
    tester,
  ) async {
    final gateway = Gateway(), processor = Processor();
    await mount(tester, gateway, processor);
    await tap(tester, 'product-cutout-prepare');
    final pending = Completer<ProductCutoutPublishResult>();
    gateway.pendingPublish = pending;
    await tester.ensureVisible(find.byKey(const Key('product-cutout-publish')));
    await tester.tap(find.byKey(const Key('product-cutout-publish')));
    await tester.pump(); // The publication is intentionally still in flight.
    gateway.sourceBytes = Uint8List.fromList([4, 5, 6]);
    gateway.snapshot = {'object_id': 'source-B', 'version': 2};
    processor.resultBytes = Uint8List.fromList([7, 8, 9]);
    await mount(tester, gateway, processor, path: 'new-original');
    expect(processor.runs, 1);
    final loadsBeforeOldCompletion = gateway.loads;
    gateway.pendingPublish = null;
    pending.complete(
      const ProductCutoutPublishResult(ProductCutoutPublishStatus.published),
    );
    await tester.pumpAndSettle();
    expect(gateway.loads, loadsBeforeOldCompletion);
    expect(find.text('Selection published.'), findsNothing);
    await tap(tester, 'product-cutout-prepare');
    expect(processor.runs, 2);
    await tester.tap(find.text('Remove background').last);
    await tester.pumpAndSettle();
    await tap(tester, 'product-cutout-publish');
    expect(gateway.requests.last.original.sourceKey, 'new-original');
    expect(gateway.requests.last.original.bytes, gateway.sourceBytes);
    expect(gateway.requests.last.candidate, processor.resultBytes);
  });
  testWidgets(
    'existing products prepare locally and require explicit publication choice',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor);
      expect(gateway.loads, 0);
      await tap(tester, 'product-cutout-prepare');
      expect(processor.runs, 1);
      expect(gateway.requests, isEmpty);
      await tester.tap(find.text('Remove background').last);
      await tester.pumpAndSettle();
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, isNotNull);
      expect(find.text('Selection published.'), findsOneWidget);
    },
  );
  testWidgets('failed processing keeps Original available and retries', (
    tester,
  ) async {
    final gateway = Gateway(), processor = Processor()..fail = true;
    await mount(tester, gateway, processor);
    await tap(tester, 'product-cutout-prepare');
    expect(find.textContaining('Your original is safe'), findsOneWidget);
    expect(gateway.requests, isEmpty);
    await tap(tester, 'product-cutout-publish');
    expect(gateway.requests.single.candidate, isNull);
    processor.fail = false;
    await tap(tester, 'product-cutout-prepare');
    expect(processor.runs, 2);
  });
  testWidgets('existing alpha publishes Original without a candidate upload', (
    tester,
  ) async {
    final gateway = Gateway(), processor = Processor()..transparent = true;
    await mount(tester, gateway, processor);
    await tap(tester, 'product-cutout-prepare');
    expect(find.textContaining('no segmentation was run'), findsOneWidget);
    final selection = tester.widget<SegmentedButton<bool>>(
      find.byType(SegmentedButton<bool>),
    );
    expect(selection.selected, {false});
    expect(selection.segments.last.enabled, isFalse);
    await tap(tester, 'product-cutout-publish');
    expect(gateway.requests.single.candidate, isNull);
  });
  testWidgets('uncertain publication retries identical request and selection', (
    tester,
  ) async {
    final gateway = Gateway()..status = ProductCutoutPublishStatus.uncertain,
        processor = Processor();
    await mount(tester, gateway, processor);
    await tap(tester, 'product-cutout-prepare');
    await tap(tester, 'product-cutout-publish');
    await tap(tester, 'product-cutout-publish');
    expect(gateway.requests[0].id, gateway.requests[1].id);
    expect(
      gateway.requests.every((request) => request.candidate == null),
      isTrue,
    );
  });
  testWidgets(
    'successful upload loads only Original until explicit preparation',
    (tester) async {
      final gateway = Gateway(), processor = Processor();
      await mount(tester, gateway, processor, path: null);
      await mount(tester, gateway, processor, path: 'new-original');
      expect(gateway.loads, 1);
      expect(processor.runs, 0);
      expect(gateway.requests, isEmpty);
      await tap(tester, 'product-cutout-publish');
      expect(gateway.requests.single.candidate, isNull);
      expect(processor.runs, 0);
      await tap(tester, 'product-cutout-prepare');
      expect(processor.runs, 1);
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {false},
      );
    },
  );
  testWidgets('cancel discards late candidate and retains original bytes', (
    tester,
  ) async {
    final gateway = Gateway(),
        processor = Processor()..pending = Completer<ProductCutoutCandidate>();
    await mount(tester, gateway, processor);
    await tester.tap(find.byKey(const Key('product-cutout-prepare')));
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('product-cutout-cancel')));
    await tester.tap(find.byKey(const Key('product-cutout-cancel')));
    await tester.pumpAndSettle();
    expect(processor.cancels, 1);
    expect(gateway.requests, isEmpty);
    processor.pending!.complete(
      ProductCutoutCandidate(
        bytes: pixels,
        mimeType: 'image/png',
        width: 1,
        height: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Remove background'), findsOneWidget);
    await tap(tester, 'product-cutout-publish');
    expect(gateway.requests.single.candidate, isNull);
  });
  testWidgets(
    'retry readiness requires a candidate, not the prior Original publish button',
    (tester) async {
      final gateway = Gateway(), processor = Processor()..fail = true;
      await mount(tester, gateway, processor);
      await tap(tester, 'product-cutout-prepare');
      final publish = find.byKey(const Key('product-cutout-publish'));
      bool canPublish() =>
          tester.widget<FilledButton>(publish).onPressed != null;
      bool canRemove() => tester
          .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
          .segments
          .singleWhere((segment) => segment.value)
          .enabled;
      // A failed fetch deliberately leaves Original publishable, without a mask.
      expect(canPublish(), isTrue);
      expect(canRemove(), isFalse);
      processor.fail = false;
      processor.pending = Completer<ProductCutoutCandidate>();
      await tester.ensureVisible(
        find.byKey(const Key('product-cutout-prepare')),
      );
      await tester.tap(find.byKey(const Key('product-cutout-prepare')));
      // Pointer dispatch alone is not a rendered loading/completion barrier.
      // This is the stale enabled state that the old E2E predicate accepted.
      expect(canPublish(), isTrue);
      expect(canRemove(), isFalse);
      await tester.pump();
      await tester.pump();
      expect(canPublish(), isFalse);
      expect(canRemove(), isFalse);
      expect(gateway.requests, isEmpty);
      processor.pending!.complete(
        ProductCutoutCandidate(
          bytes: pixels,
          mimeType: 'image/png',
          width: 1,
          height: 1,
        ),
      );
      await tester.pumpAndSettle();
      expect(canRemove(), isTrue);
      expect(canPublish(), isTrue);
      expect(gateway.requests, isEmpty);
    },
  );
}
