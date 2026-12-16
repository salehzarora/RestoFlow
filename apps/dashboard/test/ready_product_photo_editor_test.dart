import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_editor.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_gateway.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_processor.dart';
import 'package:restoflow_dashboard/src/storefront/ready_product_photo.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'product_cutout_editor_test.dart' show Gateway, Processor, item, tap;

const _pick = 'product-photo-pick';
const _publish = 'product-cutout-publish';
const _review = 'product-photo-review';
const _ready = 'product-photo-ready';
const _original = 'product-photo-original';
const _cutout = 'product-photo-cutout';

PickedMenuImage _file([String type = 'image/png']) => PickedMenuImage(
  bytes: base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  ),
  mimeType: type,
  fileName: 'private-filename.png',
);

// A separately prepared 3x2 image with transparency and a different aspect
// ratio from the input. Real decoder and PNG marker tests live beside this file.
ProductCutoutCandidate _photo({
  bool alreadyTransparent = true,
}) => ProductCutoutCandidate(
  bytes: base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAYAAACddGYaAAAAGUlEQVR4nGP4z8Dwn+E/AwMDw/8GRjAHCgBtwAZ8Q4DHHAAAAABJRU5ErkJggg==',
  ),
  mimeType: 'image/png',
  width: 3,
  height: 2,
  alreadyTransparent: alreadyTransparent,
);

Future<void> _show(
  WidgetTester t,
  Gateway gateway,
  Processor processor, {
  Future<PickedMenuImage?> Function()? pick,
  Future<ProductCutoutCandidate> Function(PickedMenuImage)? prepare,
  String? path = 'original',
  String branch = 'north',
  bool removal = true,
  String locale = 'en',
}) async {
  await t.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProductCutoutEditor(
            key: const Key('editor'),
            item: item(path, branch: branch),
            gateway: gateway,
            processor: processor,
            removalEnabled: removal,
            pickPhoto: pick ?? () async => _file(),
            preparePhoto: prepare ?? (_) async => _photo(),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

bool _canPublish(WidgetTester t) =>
    t.widget<FilledButton>(find.byKey(const Key(_publish))).onPressed != null;

// The publisher assigns a selection ID even when the owner chose Original.
class _OriginalSelection extends Gateway {
  _OriginalSelection({this.verified = false, this.stale = false});
  final bool verified, stale;
  @override
  Future<ProductCutoutOriginal> loadOriginal(
    MenuItem item, {
    bool includeSelectedCutout = false,
  }) async => ProductCutoutOriginal(
    bytes: _file().bytes,
    mimeType: 'image/png',
    sourceKey: item.imagePath!,
    sourceGeneration: 'original-generation',
    selectedDerivativeId: 'published-original',
    selectedOriginal: verified,
    selectionStale: stale,
  );
}

void main() {
  testWidgets(
    'summary distinguishes original, menu choice and details from a local draft',
    (t) async {
      final gateway = _OriginalSelection(verified: true);
      await _show(t, gateway, Processor());
      expect(find.text('Review to check'), findsOneWidget);
      await tap(t, _review);
      expect(find.text('Original selected'), findsOneWidget);
      expect(_canPublish(t), isFalse);
      await tap(t, _pick);
      expect(find.text('Original selected'), findsOneWidget);
      expect(_canPublish(t), isTrue);
      expect(gateway.requests, isEmpty);
      await tap(t, 'product-detail-publish-original');
      expect(find.text('Original published'), findsOneWidget);
      expect(find.text('Original selected'), findsOneWidget);
      expect(gateway.requests, isEmpty);
    },
  );

  testWidgets(
    'a stale derivative prompts republishing without silently writing',
    (t) async {
      final gateway = _OriginalSelection(stale: true);
      await _show(t, gateway, Processor());
      await tap(t, _review);
      expect(find.text('Republish after replacement'), findsOneWidget);
      expect(find.text('Original selected'), findsNothing);
      expect(gateway.requests, isEmpty);
      expect(_canPublish(t), isTrue);
    },
  );

  testWidgets('reviewing a published original does not report a failed load', (
    t,
  ) async {
    final gateway = _OriginalSelection();
    final processor = Processor();
    await _show(t, gateway, processor);
    await tap(t, _review);
    expect(find.text('Original'), findsWidgets);
    expect(find.textContaining('Could not load'), findsNothing);
    expect(
      find.textContaining('Only the original is available'),
      findsOneWidget,
    );
    expect(gateway.requests, isEmpty);
    expect(processor.runs, 0);
    await tap(t, _pick);
    expect(find.textContaining('Only the original is available'), findsNothing);
    expect(find.byKey(const Key(_ready)), findsOneWidget);
  });

  testWidgets('discard restores the currently published photo with no write', (
    t,
  ) async {
    final saved = await t.runAsync(
      () => prepareReadyProductPhoto(
        PickedMenuImage(
          bytes: _photo().bytes,
          mimeType: 'image/png',
          fileName: 'published.png',
        ),
      ),
    );
    final gateway = Gateway()..savedCutout = saved;
    final processor = Processor();
    await _show(t, gateway, processor);
    await tap(t, _pick);
    expect(_canPublish(t), isTrue);
    await tap(t, 'product-photo-discard');
    expect(find.byKey(const Key(_ready)), findsOneWidget);
    expect(find.byKey(const Key('product-photo-discard')), findsNothing);
    expect(find.byKey(const Key('product-cutout-edit')), findsNothing);
    expect(_canPublish(t), isFalse);
    expect(gateway.requests, isEmpty);
    expect(processor.runs, 0);
  });

  testWidgets(
    'picking a file directly retains the existing cutout for comparison',
    (t) async {
      final gateway = Gateway()
        ..savedCutout = ProductCutoutCandidate(
          bytes: _photo().bytes,
          mimeType: 'image/png',
          width: 3,
          height: 2,
        );
      final processor = Processor();
      await _show(t, gateway, processor);
      await tap(t, _pick);
      expect(find.byKey(const Key(_ready)), findsOneWidget);
      expect(find.byKey(const Key(_cutout)), findsOneWidget);
      expect(_canPublish(t), isTrue);
      await tap(t, 'product-photo-discard');
      expect(find.byKey(const Key(_ready)), findsNothing);
      expect(_canPublish(t), isFalse);
      expect(gateway.requests, isEmpty);
    },
  );

  testWidgets(
    'a published website angle reopens separately from the original cutout',
    (t) async {
      final ready = await t.runAsync(
        () => prepareReadyProductPhoto(
          PickedMenuImage(
            bytes: _photo().bytes,
            mimeType: 'image/png',
            fileName: 'angle.png',
          ),
        ),
      );
      expect(ready, isNotNull);
      final gateway = Gateway()..savedCutout = ready;
      final processor = Processor();
      await _show(t, gateway, processor);
      await tap(t, _review);
      expect(find.byKey(const Key(_ready)), findsOneWidget);
      expect(find.text('Website photo selected'), findsOneWidget);
      expect(_canPublish(t), isFalse);
      expect(processor.runs, 0);
      expect(find.byKey(const Key('product-cutout-edit')), findsNothing);
      await tap(t, 'product-cutout-prepare');
      expect(processor.runs, 1);
      await tap(t, _cutout);
      await tap(t, 'product-cutout-edit');
      expect(processor.edits.single.base, same(processor.resultBytes));
      expect(processor.edits.single.base, isNot(same(ready!.bytes)));
      await tap(t, _ready);
      expect(_canPublish(t), isFalse);
      expect(gateway.requests, isEmpty);
      await tap(t, _original);
      await tap(t, _publish);
      expect(gateway.requests.single.candidate, isNull);
      expect(gateway.detailRequests, isEmpty);
    },
  );

  testWidgets(
    'the option requires a saved original and cannot write a missing source',
    (t) async {
      final gateway = Gateway();
      await _show(t, gateway, Processor(), path: null);
      expect(find.byKey(const Key(_pick)), findsNothing);
      expect(find.byKey(const Key(_publish)), findsNothing);
      expect(gateway.loads, 0);
      expect(gateway.requests, isEmpty);
    },
  );

  testWidgets(
    'same-key original replacement invalidates the local ready photo',
    (t) async {
      final gateway = Gateway();
      final processor = Processor();
      await _show(t, gateway, processor);
      await tap(t, _pick);
      expect(find.byKey(const Key(_ready)), findsOneWidget);
      gateway.snapshot = {...gateway.snapshot, 'version': 2};
      await tap(t, 'product-cutout-load-original');
      expect(find.byKey(const Key(_ready)), findsNothing);
      expect(gateway.requests, isEmpty);
      await tap(t, _publish);
      expect(gateway.requests.single.candidate, isNull);
      expect(
        gateway.requests.single.original.sourceGeneration,
        contains('"version":2'),
      );
      expect(processor.runs, 0);
    },
  );

  testWidgets('cancel and unsupported file leave a new editor untouched', (
    t,
  ) async {
    final gateway = Gateway();
    final processor = Processor();
    PickedMenuImage? input;
    var prepares = 0;
    await _show(
      t,
      gateway,
      processor,
      pick: () async => input,
      prepare: (_) async {
        prepares++;
        return _photo();
      },
    );
    await tap(t, _pick);
    expect(find.byKey(const Key(_review)), findsOneWidget);
    input = _file('image/gif');
    await tap(t, _pick);
    expect(find.textContaining('Choose a valid, still PNG'), findsOneWidget);
    expect(prepares, 0);
    expect(gateway.loads, 0);
    expect(gateway.requests, isEmpty);
    expect(gateway.detailRequests, isEmpty);
    expect(processor.runs, 0);
    expect(find.byKey(const Key(_ready)), findsNothing);
    expect(find.byKey(const Key(_publish)), findsNothing);
  });

  testWidgets(
    'source check failure never makes an imported photo publishable',
    (t) async {
      final gateway = Gateway()..failLoad = true;
      final processor = Processor();
      await _show(t, gateway, processor);
      await tap(t, _pick);
      expect(find.textContaining('Could not verify'), findsOneWidget);
      expect(find.byKey(const Key(_ready)), findsNothing);
      expect(find.byKey(const Key(_publish)), findsNothing);
      gateway.failLoad = false;
      await tap(t, _pick);
      expect(_canPublish(t), isTrue);
      expect(gateway.requests, isEmpty);
      expect(processor.runs, 0);
    },
  );

  testWidgets(
    'import is local even without removal, and retry binds the same request and bytes',
    (t) async {
      final gateway = Gateway()..status = ProductCutoutPublishStatus.uncertain;
      final processor = Processor()..unsupported = true;
      final photo = _photo();
      var picks = 0;
      await _show(
        t,
        gateway,
        processor,
        removal: false,
        pick: () async {
          picks++;
          return _file();
        },
        prepare: (_) async => photo,
      );
      await tap(t, _pick);
      expect(find.byKey(const Key(_original)), findsOneWidget);
      expect(find.byKey(const Key(_ready)), findsOneWidget);
      expect(find.byKey(const Key('product-cutout-edit')), findsNothing);
      expect(gateway.requests, isEmpty);
      await tap(t, _publish);
      final first = gateway.requests.single;
      expect(first.candidate, photo.bytes);
      expect(first.original.bytes, gateway.sourceBytes);
      expect(first.item.imagePath, 'original');
      expect(first.item.branchId, 'north');
      await tap(t, _pick);
      await tap(t, _original);
      expect(picks, 1);
      gateway.status = ProductCutoutPublishStatus.published;
      await tap(t, _publish);
      expect(gateway.requests.length, 2);
      expect(gateway.requests.last.id, first.id);
      expect(gateway.requests.last.candidate, first.candidate);
      expect(_canPublish(t), isFalse);
      expect(gateway.detailRequests, isEmpty);
      expect(processor.runs, 0);
      expect(processor.edits, isEmpty);
    },
  );

  testWidgets(
    'replacement, cancellation and decoder failure preserve the correct local selection',
    (t) async {
      final gateway = Gateway();
      final processor = Processor();
      final a = _photo(), b = _photo();
      ProductCutoutCandidate? next = a;
      var cancelled = false;
      await _show(
        t,
        gateway,
        processor,
        pick: () async => cancelled ? null : _file(),
        prepare: (_) async =>
            next ?? (throw const FormatException('private decoder error')),
      );
      await tap(t, _pick);
      await tap(t, _publish);
      expect(_canPublish(t), isFalse);
      cancelled = true;
      await tap(t, _pick);
      expect(_canPublish(t), isFalse);
      cancelled = false;
      next = null;
      await tap(t, _pick);
      expect(find.textContaining('private decoder error'), findsNothing);
      expect(find.byKey(const Key(_ready)), findsOneWidget);
      expect(_canPublish(t), isFalse);
      next = b;
      await tap(t, _pick);
      expect(_canPublish(t), isTrue);
      expect(gateway.requests, hasLength(1));
      await tap(t, _publish);
      expect(gateway.requests.last.candidate, same(b.bytes));
      expect(gateway.requests.last.id, isNot(gateway.requests.first.id));
      expect(gateway.detailRequests, isEmpty);
      expect(processor.runs, 0);
    },
  );

  testWidgets(
    'saved cutout, ready image and original remain independently selectable',
    (t) async {
      final saved = _photo(alreadyTransparent: false);
      final ready = _photo();
      final gateway = Gateway()..savedCutout = saved;
      final processor = Processor();
      await _show(t, gateway, processor, prepare: (_) async => ready);
      await tap(t, _review);
      expect(_canPublish(t), isFalse);
      await tap(t, _pick);
      await tap(t, _cutout);
      expect(_canPublish(t), isFalse);
      await tap(t, _ready);
      expect(gateway.requests, isEmpty);
      await tap(t, _publish);
      expect(gateway.requests.single.candidate, same(ready.bytes));
      await tap(t, _cutout);
      await tap(t, _publish);
      expect(gateway.requests.last.candidate, same(saved.bytes));
      await tap(t, _original);
      await tap(t, _publish);
      expect(gateway.requests.last.candidate, isNull);
      expect(gateway.requests.map((r) => r.id).toSet(), hasLength(3));
      expect(gateway.detailRequests, isEmpty);
      expect(processor.runs, 0);
      expect(processor.edits, isEmpty);
    },
  );

  testWidgets('a late local decode cannot attach a photo to another branch', (
    t,
  ) async {
    final gateway = Gateway();
    final processor = Processor();
    final pending = Completer<ProductCutoutCandidate>();
    var preparing = false;
    await _show(
      t,
      gateway,
      processor,
      prepare: (_) {
        preparing = true;
        return pending.future;
      },
    );
    final picker = find.byKey(const Key(_pick));
    await t.ensureVisible(picker);
    await t.tap(picker);
    await t.pump();
    expect(preparing, isTrue);
    await _show(t, gateway, processor, branch: 'south');
    pending.complete(_photo());
    await t.pumpAndSettle();
    expect(find.byKey(const Key(_ready)), findsNothing);
    expect(gateway.requests, isEmpty);
    await tap(t, _publish);
    expect(gateway.requests.single.item.branchId, 'south');
    expect(gateway.requests.single.candidate, isNull);
  });

  for (final locale in ['ar', 'he', 'en']) {
    testWidgets('narrow $locale editor offers an explicit ready photo choice', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 740);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final gateway = Gateway();
      await _show(t, gateway, Processor(), locale: locale);
      await tap(t, _pick);
      await tap(t, _original);
      await tap(t, _ready);
      await tap(t, _publish);
      expect(gateway.requests.single.candidate, isNotNull);
      expect(t.takeException(), isNull);
    });
  }
}
