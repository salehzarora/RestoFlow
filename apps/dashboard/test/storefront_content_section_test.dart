import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_content_models.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_color_picker.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_content_repository.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_content_section.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_media_publisher.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_sources.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_scene_preset_dialog.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'package:restoflow_dashboard/src/storefront/storefront_welcome_video_library.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_welcome_video_models.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_welcome_video_editor.dart';

import 'helpers/storefront_content_groups.dart';

const restaurant = '22222222-2222-4222-8222-222222222222';
const branch = '33333333-3333-4333-8333-333333333333';
const item = '44444444-4444-4444-8444-444444444444';
const category = '55555555-5555-4555-8555-555555555555';
const request = '66666666-6666-4666-8666-666666666666';

class ContentRepo implements StorefrontContentRepository {
  var version = 3;
  var doc = StorefrontContentDocument.fromJson(
    StorefrontContentDocument.defaults(headline: 'طَعْم رائع'),
  );
  final calls = <StorefrontContentAttempt>[];
  var status = StorefrontContentWriteStatus.ok;
  var readStatus = StorefrontContentReadStatus.ok;
  String? invalidReason, invalidField;
  final warnings = <StorefrontContentWarning>[];
  final mediaRows = <StorefrontContentMediaRow>[];
  @override
  Future<StorefrontContentRead> readContent() async => StorefrontContentRead(
    readStatus,
    snapshot: readStatus == StorefrontContentReadStatus.ok
        ? StorefrontContentSnapshot(
            restaurantId: restaurant,
            version: version,
            branchId: branch,
            document: doc,
            warnings: warnings,
          )
        : null,
  );
  @override
  Future<StorefrontContentMediaList?> listContentMedia() async =>
      StorefrontContentMediaList(version: version, rows: mediaRows);
  @override
  StorefrontContentAttempt prepareContent({
    required int expectedVersion,
    required String expectedBranchId,
    required StorefrontContentDocument document,
  }) => StorefrontContentAttempt(
    requestId: request,
    expectedVersion: expectedVersion,
    expectedBranchId: expectedBranchId,
    document: document,
  );
  @override
  Future<StorefrontContentWrite> saveContent(
    StorefrontContentAttempt attempt,
  ) async {
    calls.add(attempt);
    if (status == StorefrontContentWriteStatus.ok) {
      doc = attempt.document;
      version++;
    }
    return StorefrontContentWrite(
      status,
      attempt: attempt,
      version: version,
      reason: invalidReason,
      field: invalidField,
    );
  }
}

class WelcomeContentRepo extends ContentRepo
    implements StorefrontWelcomeVideoLibrary {
  int videoReads = 0;
  @override
  Future<List<StorefrontWelcomeVideoMedia>?> listWelcomeVideos() async {
    videoReads++;
    final key = '${'a' * 32}/${'b' * 64}.mp4';
    return [
      StorefrontWelcomeVideoMedia.fromJson({
        'id': request,
        'object_key': key,
        'content_hash': 'b' * 64,
        'mime_type': 'video/mp4',
        'width': 540,
        'height': 864,
        'duration_ms': 12042,
        'bytes': 660459,
        'published': true,
        'url': '/storage/v1/object/public/storefront-welcome-videos/$key',
      }),
    ];
  }
}

class ContentCatalog implements StorefrontContentCatalog {
  final branches = <String>[];
  @override
  Future<StorefrontContentCatalogData?> loadContent(String id) async {
    branches.add(id);
    return const StorefrontContentCatalogData(
      categories: [
        StorefrontContentChoice(id: category, name: 'Stored category'),
      ],
      items: [
        StorefrontContentChoice(
          id: item,
          name: 'Stored item',
          categoryId: category,
          hasSourceImage: true,
        ),
      ],
    );
  }
}

class PublisherInvoker implements StorefrontFunctionInvoker {
  final calls = <Map<String, Object?>>[];
  @override
  Future<StorefrontFunctionReply> invoke(Map<String, Object?> body) async {
    calls.add(body);
    return StorefrontFunctionReply.fromHttp(200, {
      'ok': true,
      'status': 'published',
      'media': {
        'id': request,
        'object_key': 'synthetic/w960.webp',
        'content_hash': 'a' * 64,
        'width': 960,
        'height': 640,
        'bytes': 100,
        'variant': 'w960',
        'source_bucket': 'restaurant-logos',
        'source_key': 'synthetic/logo.png',
        'state': 'published',
      },
    });
  }
}

Future<void> mount(
  WidgetTester tester,
  ContentRepo repo, {
  String locale = 'en',
  bool enabled = true,
  PublisherInvoker? invoker,
  ContentCatalog? catalog,
  double width = 1024,
  double textScale = 1,
  Uri Function(String)? publicUrlFor,
  bool openGroups = true,
  StorefrontWelcomeImageBuilder? welcomeImageEditor,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  late StateSetter update;
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: StorefrontContentSection(
                  repository: repo,
                  catalog: catalog ?? ContentCatalog(),
                  profileVersion: repo.version,
                  savedBranchId: branch,
                  enabled: enabled,
                  welcomeImageEditor: welcomeImageEditor,
                  publicUrlFor: publicUrlFor,
                  onRefresh: () async {
                    update(() {});
                    return StorefrontContentRefresh(
                      profileRead: true,
                      mediaRead: true,
                      version: repo.version,
                      branchId: branch,
                    );
                  },
                  onDraftChanged: (_) {},
                  onBusyChanged: (_) {},
                  publisher: invoker == null
                      ? null
                      : StorefrontMediaPublisher(
                          invoker: invoker,
                          organizationId: restaurant,
                          restaurantId: restaurant,
                          retryDelay: Duration.zero,
                        ),
                  sources: const StorefrontSourceOptions(
                    receiptLogoKey: 'synthetic/logo.png',
                  ),
                  reloadSources: () async => const StorefrontSourceOptions(
                    receiptLogoKey: 'synthetic/logo.png',
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (openGroups &&
      find.byKey(const Key('content-group-appearance')).evaluate().isNotEmpty) {
    for (final group in [
      'welcome-options',
      'appearance',
      'background',
      'editorial',
      'media',
    ]) {
      await setContentGroup(tester, group);
    }
  }
}

Future<void> edit(WidgetTester tester, String key, String text) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

Finder _field(String path) => find.byWidgetPredicate((widget) {
  final key = widget.key;
  return key is ValueKey<String> && key.value.startsWith('content-$path-');
});

Future<void> _saveContent(WidgetTester tester) async {
  final button = find.byKey(const Key('content-save'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'editing one category keeps hidden image, stamp and both announcement forms',
    (tester) async {
      final repo = ContentRepo();
      final saved = repo.doc.editableCopy()
        ..['announcement_text'] = 'Previous message'
        ..['announcement_segments'] = ['Friday', 'Special']
        ..['category_presentation'] = [
          {
            'category_id': category,
            'heading': 'Before',
            'blurb': null,
            'image_fit': 'whole-image',
            'card_layout': 'cutout',
            'editorial_media_id': request,
          },
        ];
      (saved['hero'] as Map)['stamp'] = 'Popular';
      repo.doc = StorefrontContentDocument.fromJson(saved);
      await mount(tester, repo, locale: 'ar', catalog: ContentCatalog());
      expect(
        _field('select-category_presentation.0.editorial_media_id'),
        findsNothing,
      );
      expect(_field('hero.stamp'), findsNothing);
      expect(_field('announcement_text'), findsNothing);
      expect(_field('announcement_segments.0'), findsOneWidget);
      expect(repo.calls, isEmpty);
      final heading = _field('category_presentation.0.heading');
      await tester.ensureVisible(heading);
      await tester.enterText(heading, 'After');
      await tester.pumpAndSettle();
      await _saveContent(tester);
      (saved['category_presentation'] as List).single['heading'] = 'After';
      expect(repo.calls.single.document.json, saved);
    },
  );

  testWidgets(
    'one announcement editor restores long text after the last segment is removed',
    (tester) async {
      final repo = ContentRepo();
      final previous = 'a' * 240;
      final saved = repo.doc.editableCopy()..['announcement_text'] = previous;
      repo.doc = StorefrontContentDocument.fromJson(saved);
      await mount(tester, repo, locale: 'he', catalog: ContentCatalog());
      final start = find.byKey(const Key('content-use-segments'));
      expect(_field('announcement_text'), findsOneWidget);
      expect(_field('announcement_segments.0'), findsNothing);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      expect(_field('announcement_text'), findsNothing);
      await tester.enterText(_field('announcement_segments.0'), 'Today');
      await tester.pumpAndSettle();
      await _saveContent(tester);
      expect(repo.calls.single.document.json, {
        ...saved,
        'announcement_segments': ['Today'],
      });
      final remove = find.descendant(
        of: find.byKey(const Key('content-announcement')),
        matching: find.byIcon(Icons.remove_circle_outline),
      );
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(_field('announcement_text')).initialValue,
        previous,
      );
      await _saveContent(tester);
      expect(repo.calls, hasLength(2));
      expect(repo.doc.json, saved);
    },
  );

  testWidgets('the stamp belongs only to the selected featured dish', (
    tester,
  ) async {
    final repo = ContentRepo();
    final saved = repo.doc.editableCopy()
      ..['appearance'] = {
        'text_color': null,
        'button_text_color': null,
        'menu_intro_visible': false,
      };
    (saved['hero'] as Map<String, dynamic>).addAll({
      'mode': 'item',
      'item_id': item,
      'stamp': 'Popular',
    });
    repo.doc = StorefrontContentDocument.fromJson(saved);
    await mount(tester, repo, catalog: ContentCatalog());
    final stamp = _field('hero.stamp');
    expect(
      find.descendant(
        of: find.byKey(const Key('content-group-editorial')),
        matching: stamp,
      ),
      findsOneWidget,
    );
    expect(stamp, findsOneWidget);
    final hidden = find.byKey(const Key('content-featured-intro-hidden'));
    expect(hidden, findsOneWidget);
    tester
        .widget<DropdownButtonFormField<String>>(_field('select-hero.mode'))
        .onChanged!('editorial');
    await tester.pumpAndSettle();
    expect(stamp, findsNothing);
    expect(hidden, findsNothing);
    await _saveContent(tester);
    (saved['hero'] as Map)['mode'] = 'editorial';
    expect(repo.calls.single.document.json, saved);
  });

  testWidgets(
    'welcome video selection stays draft until ordinary content CAS and reread',
    (tester) async {
      final repo = WelcomeContentRepo();
      final appearance = <String, Object?>{
        'text_color': '#fff1da',
        'button_text_color': '#20140c',
        'welcome_media_type': null,
        'welcome_video_media_id': null,
        'site_theme': 'light',
        'menu_background_dim': 15,
      };
      repo.doc = StorefrontContentDocument.fromJson(
        repo.doc.editableCopy()..['appearance'] = appearance,
      );
      await mount(tester, repo, openGroups: false);
      await edit(
        tester,
        'content-hero-headline',
        'Welcome draft before choosing a video',
      );
      final mode = find.byKey(const ValueKey('welcome-video-mode-legacy'));
      tester.widget<DropdownButtonFormField<String>>(mode).onChanged!('video');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<StorefrontWelcomeVideoEditor>(
              find.byType(StorefrontWelcomeVideoEditor),
            )
            .canPublish,
        isTrue,
        reason:
            'Choosing video must not require saving unrelated text or mode first',
      );
      final selection = find.byKey(
        const ValueKey('welcome-video-selection-none'),
      );
      tester.widget<DropdownButtonFormField<String>>(selection).onChanged!(
        request,
      );
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      final save = find.byKey(const Key('content-welcome-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repo.calls, hasLength(1));
      expect(
        repo.calls.single.document.json['hero_headline'],
        'Welcome draft before choosing a video',
      );
      expect(repo.calls.single.expectedBranchId, branch);
      expect(repo.calls.single.document.json['appearance'], {
        ...appearance,
        'welcome_media_type': 'video',
        'welcome_video_media_id': request,
      });
      expect(repo.videoReads, greaterThanOrEqualTo(2));
      expect(
        find.byKey(const ValueKey('welcome-video-mode-video')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('welcome-video-selection-$request')),
        findsOneWidget,
      );
    },
  );
  testWidgets('denied content read never loads the welcome video catalogue', (
    tester,
  ) async {
    final repo = WelcomeContentRepo()
      ..readStatus = StorefrontContentReadStatus.denied;
    await mount(tester, repo, openGroups: false);
    expect(repo.videoReads, 0);
    expect(find.byKey(const Key('welcome-video-editor')), findsNothing);
  });
  testWidgets(
    'welcome groups each text and image once and saves only explicit content',
    (tester) async {
      final repo = ContentRepo();
      var imageActions = 0;
      await mount(
        tester,
        repo,
        openGroups: false,
        welcomeImageEditor:
            ({required enabled, required contentDirty, required prepareSave}) =>
                TextButton(
                  key: const Key('welcome-image-action'),
                  onPressed: () => imageActions++,
                  child: const Text('Existing image action'),
                ),
      );
      final welcome = find.byKey(const Key('content-group-welcome'));
      expect(welcome, findsOneWidget);
      expect(
        find.descendant(
          of: welcome,
          matching: find.byKey(const Key('content-hero-headline')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: welcome,
          matching: find.byKey(const Key('welcome-image-action')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('content-hero-headline')), findsOneWidget);
      expect(find.byKey(const Key('content-headline-selection')), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('content-welcome-save'))).dy,
        greaterThan(
          tester
              .getBottomLeft(find.byKey(const Key('welcome-image-action')))
              .dy,
        ),
        reason:
            'The visible welcome save follows both background controls, not only the text fields',
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('content-welcome-save')))
            .onPressed,
        isNull,
      );
      await edit(tester, 'content-hero-headline', 'A new welcome');
      expect(repo.calls, isEmpty);
      final save = find.byKey(const Key('content-welcome-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repo.calls, hasLength(1));
      expect(repo.calls.single.expectedBranchId, branch);
      expect(repo.calls.single.expectedVersion, 3);
      expect(repo.calls.single.document.json['hero_headline'], 'A new welcome');
      expect(
        imageActions,
        0,
        reason:
            'Content save never invokes the independent profile media action',
      );
      expect(repo.doc.json['hero_headline'], 'A new welcome');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('image selection stays enabled for unsaved welcome content', (
    tester,
  ) async {
    final repo = ContentRepo();
    bool? prepared;
    await mount(
      tester,
      repo,
      welcomeImageEditor:
          ({required enabled, required contentDirty, required prepareSave}) =>
              TextButton(
                onPressed: enabled && contentDirty
                    ? () async => prepared = await prepareSave()
                    : null,
                child: const Text('Confirm image and content'),
              ),
    );
    final legacyMode = find.byKey(const ValueKey('welcome-video-mode-legacy'));
    await tester.ensureVisible(legacyMode);
    await tester.tap(legacyMode);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Image').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome-video-upload')), findsNothing);
    expect(repo.calls, isEmpty);
    await edit(tester, 'content-hero-headline', 'Image welcome');
    final confirm = find.text('Confirm image and content');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(prepared, isTrue);
    expect(repo.calls.single.expectedVersion, 3);
    expect(repo.doc.json['hero_headline'], 'Image welcome');
    expect((repo.doc.json['appearance'] as Map)['welcome_media_type'], 'image');
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Arabic welcome controls fit a narrow dashboard and disabled edits never write',
    (tester) async {
      final repo = ContentRepo();
      await mount(
        tester,
        repo,
        locale: 'ar',
        width: 360,
        textScale: 1.5,
        enabled: false,
        openGroups: false,
      );
      expect(find.text('صفحة الترحيب'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('content-hero-headline')))
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('content-welcome-save')))
            .onPressed,
        isNull,
      );
      expect(repo.calls, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'site theme keeps legacy unset until an explicit content save and retains other draft appearance',
    (tester) async {
      final repo = ContentRepo();
      final appearance = <String, Object?>{
        'text_color': '#ffffff',
        'button_text_color': '#000000',
        'font_family': 'alexandria',
        'menu_background_media_id': null,
        'menu_background_dim': 0,
        'scene_preset': 'reference_dark',
      };
      repo.doc = StorefrontContentDocument.fromJson(
        repo.doc.editableCopy()..['appearance'] = appearance,
      );
      await mount(tester, repo, locale: 'ar');
      final theme = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<String> &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'content-appearance.site_theme-',
            ),
      );
      expect(repo.calls, isEmpty);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('content-save')))
            .onPressed,
        isNull,
      );
      expect(find.text('مظهر الموقع'), findsOneWidget);
      // Opening and selecting the existing legacy choice does not manufacture a write.
      tester.widget<DropdownButtonFormField<String>>(theme).onChanged!('');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('content-save')))
            .onPressed,
        isNull,
      );
      tester.widget<DropdownButtonFormField<String>>(theme).onChanged!('light');
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      expect(
        find.byKey(const Key('content-site-theme-contrast-notice')),
        findsOneWidget,
      );
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.calls, hasLength(1));
      expect(repo.calls.single.expectedVersion, 3);
      expect(repo.calls.single.expectedBranchId, branch);
      expect(repo.doc.json['appearance'], {
        ...appearance,
        'site_theme': 'light',
      });
      tester.widget<DropdownButtonFormField<String>>(theme).onChanged!('dark');
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.doc.json['appearance'], {
        ...appearance,
        'site_theme': 'dark',
      });
      tester.widget<DropdownButtonFormField<String>>(theme).onChanged!('');
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.doc.json['appearance'], {...appearance, 'site_theme': null});
      expect(repo.calls, hasLength(3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unrelated content edit omits unselected site theme and disabled editor cannot change it',
    (tester) async {
      final repo = ContentRepo();
      await mount(tester, repo);
      await edit(
        tester,
        'content-hero-headline',
        'Existing independently saved content',
      );
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(
        repo.calls.single.document.json.containsKey('appearance'),
        isFalse,
      );
      await mount(tester, repo, enabled: false);
      final theme = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<String> &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'content-appearance.site_theme-',
            ),
      );
      expect(
        tester.widget<DropdownButtonFormField<String>>(theme).onChanged,
        isNull,
      );
      expect(repo.calls, hasLength(1));
    },
  );

  testWidgets('folding content keeps drafts and the original retry identity', (
    tester,
  ) async {
    final repo = ContentRepo();
    final saved = repo.doc.editableCopy()
      ..['announcement_text'] = 'Existing announcement'
      ..['announcement_segments'] = ['Friday', 'Special']
      ..['appearance'] = {
        'text_color': '#fafafa',
        'button_text_color': '#222222',
        'scene_preset': 'reference_dark',
        'menu_background_dim': 0,
      };
    repo.doc = StorefrontContentDocument.fromJson(saved);
    final publisher = PublisherInvoker();
    await mount(tester, repo, invoker: publisher, openGroups: false);
    for (final name in ['appearance', 'background', 'editorial', 'media']) {
      expect(find.byKey(Key('content-group-$name')), findsOneWidget);
    }
    final headline = find.byKey(const Key('content-hero-headline'));
    await setContentGroup(tester, 'welcome', expanded: false);
    expect(headline, findsNothing);
    await setContentGroup(tester, 'welcome');
    await edit(tester, 'content-hero-headline', 'Changed draft');
    final focus = tester
        .widget<EditableText>(
          find.descendant(of: headline, matching: find.byType(EditableText)),
        )
        .focusNode;
    expect(focus.hasFocus, isTrue);
    await setContentGroup(tester, 'welcome', expanded: false);
    expect(headline, findsNothing);
    expect(
      focus.hasFocus,
      isFalse,
      reason: 'A folded field must not continue receiving keyboard input',
    );
    expect(repo.calls, isEmpty);
    expect(publisher.calls, isEmpty);
    await setContentGroup(tester, 'welcome');
    expect(
      tester.widget<TextField>(headline).controller!.text,
      'Changed draft',
    );
    await setContentGroup(tester, 'welcome', expanded: false);
    repo.status = StorefrontContentWriteStatus.uncertain;
    final save = find.byKey(const Key('content-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repo.calls, hasLength(1));
    final attempt = repo.calls.single;
    expect(attempt.document.json, {...saved, 'hero_headline': 'Changed draft'});
    await setContentGroup(tester, 'welcome');
    await setContentGroup(tester, 'welcome', expanded: false);
    expect(repo.calls, hasLength(1));
    final retry = find.byKey(const Key('content-retry-save'));
    expect(tester.widget<OutlinedButton>(retry).onPressed, isNotNull);
    repo.status = StorefrontContentWriteStatus.ok;
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(repo.calls, hasLength(2));
    expect(identical(repo.calls.last, attempt), isTrue);
    expect(repo.doc.json, attempt.document.json);
    expect(publisher.calls, isEmpty);
  });

  testWidgets(
    'published image cards show measured dimensions and known usage on demand',
    (tester) async {
      final repo = ContentRepo();
      for (var index = 1; index <= 7; index++) {
        repo.mediaRows.add(
          StorefrontContentMediaRow.fromJson({
            'id': '66666666-6666-4666-8666-66666666666$index',
            'source_bucket': 'restaurant-logos',
            'source_key': 'synthetic/private.png',
            'variant': 'w960',
            'object_key': 'synthetic/public-$index.webp',
            'content_hash': 'a' * 64,
            'width': 480,
            'height': 320,
            'bytes': 100,
            'state': 'published',
            'published_at': '2026-10-22T00:00:00Z',
            'unpublished_at': null,
            'created_at': '2026-10-22T00:00:00Z',
            'in_use': index == 1 ? ['hero'] : [],
            'content_in_use': index == 2
                ? [
                    {'kind': 'menu_background'},
                  ]
                : [],
          }),
        );
      }
      final requested = <String>[];
      await mount(
        tester,
        repo,
        width: 390,
        textScale: 1.6,
        openGroups: false,
        publicUrlFor: (key) {
          requested.add(key);
          return Uri.https('example.invalid', key);
        },
      );
      expect(requested, isEmpty);
      await setContentGroup(tester, 'media');
      expect(requested.toSet(), {
        for (var index = 1; index <= 6; index++) 'synthetic/public-$index.webp',
      });
      expect(find.text('Welcome image'), findsOneWidget);
      expect(find.text('Menu background'), findsOneWidget);
      expect(find.textContaining('480×320'), findsNWidgets(6));
      expect(find.textContaining('synthetic/private.png'), findsNothing);
      final more = find.text('Show more images');
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(requested.toSet(), contains('synthetic/public-7.webp'));
      expect(repo.calls, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final dim in [0, 15, 80]) {
    testWidgets(
      'scene Apply/Cancel/save/reread preserves dim $dim and independent images/colors',
      (tester) async {
        final repo = ContentRepo();
        final appearance = {
          'text_color': '#fafafa',
          'button_text_color': '#102030',
          'font_family': 'alexandria',
          'menu_background_media_id': request,
          'menu_background_dim': dim,
        };
        repo.doc = StorefrontContentDocument.fromJson(
          repo.doc.editableCopy()..['appearance'] = appearance,
        );
        final hero = repo.doc.json['hero'];
        for (final (id, key, inUse) in [
          (request, 'synthetic/menu.webp', <String>[]),
          (item, 'synthetic/welcome.webp', ['hero']),
        ]) {
          repo.mediaRows.add(
            StorefrontContentMediaRow.fromJson({
              'id': id,
              'source_bucket': 'menu-images',
              'source_key': 'synthetic/$id.png',
              'variant': 'w960',
              'object_key': key,
              'content_hash': 'a' * 64,
              'width': 960,
              'height': 640,
              'bytes': 123,
              'state': 'published',
              'published_at': '2026-10-22T00:00:00Z',
              'unpublished_at': null,
              'created_at': '2026-10-22T00:00:00Z',
              'in_use': inUse,
              'content_in_use': <Object?>[],
            }),
          );
        }
        await mount(
          tester,
          repo,
          publicUrlFor: (key) => Uri.parse('https://example.invalid/$key'),
        );
        Future<void> tap(String key) async {
          final target = find.byKey(Key(key));
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tap('content-scene-preview');
        final dialog = tester.widget<StorefrontScenePresetDialog>(
          find.byType(StorefrontScenePresetDialog),
        );
        expect(dialog.dim, dim);
        expect(
          dialog.backgroundUrl.toString(),
          'https://example.invalid/synthetic/menu.webp',
        );
        expect(dialog.customBackground, isTrue);
        expect(dialog.sample.text, '#fafafa');
        await tap('storefront-scene-cancel');
        expect(repo.calls, isEmpty);
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('content-save')))
              .onPressed,
          isNull,
        );
        await tap('content-scene-preview');
        await tap('storefront-scene-apply');
        expect(
          repo.calls,
          isEmpty,
          reason: 'Apply only changes the content draft',
        );
        await tap('content-save');
        expect(repo.calls, hasLength(1));
        expect(repo.doc.json['appearance'], {
          ...appearance,
          'scene_preset': 'reference_dark',
        });
        expect(repo.doc.json['hero'], hero);
        await tap('content-scene-preview');
        expect(
          tester
              .widget<StorefrontScenePresetDialog>(
                find.byType(StorefrontScenePresetDialog),
              )
              .currentPreset,
          'reference_dark',
          reason: 'confirmed save was reread',
        );
        await tap('storefront-scene-legacy');
        await tap('storefront-scene-apply');
        expect(repo.calls, hasLength(1));
        await tap('content-save');
        expect(repo.doc.json['appearance'], {
          ...appearance,
          'scene_preset': null,
        });
        expect(repo.doc.json['hero'], hero);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final field in ['text_color', 'button_text_color']) {
    testWidgets(
      '$field visual picker keeps Cancel clean and saves Apply/inherit through content',
      (tester) async {
        final repo = ContentRepo();
        await mount(tester, repo);
        Future<void> tap(String key) async {
          final target = find.byKey(Key(key));
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        Future<String> select() async {
          await tap('content-appearance.$field-picker');
          final square = find.byKey(const Key('storefront-color-sv-field'));
          await tester.ensureVisible(square);
          final rect = tester.getRect(square);
          await tester.tapAt(
            Offset(rect.left + rect.width * .7, rect.top + rect.height * .3),
          );
          await tester.pumpAndSettle();
          final swatch = tester.widget<Container>(
            find.descendant(
              of: find.byKey(const Key('storefront-colorNew-swatch')),
              matching: find.byType(Container),
            ),
          );
          return storefrontFormatColor(
            (swatch.decoration as BoxDecoration).color!,
          );
        }

        await select();
        await tap('storefront-color-cancel');
        expect(repo.calls, isEmpty);
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('content-save')))
              .onPressed,
          isNull,
        );
        final hex = await select();
        await tap('storefront-color-apply');
        expect(repo.calls, isEmpty);
        await tap('content-save');
        expect((repo.doc.json['appearance'] as Map)[field], hex);
        expect(repo.calls, hasLength(1));
        // Reread and reopen reflects the authoritative stored color.
        await tap('content-appearance.$field-picker');
        final current = tester.widget<Container>(
          find.descendant(
            of: find.byKey(const Key('storefront-colorCurrent-swatch')),
            matching: find.byType(Container),
          ),
        );
        expect(
          storefrontFormatColor((current.decoration as BoxDecoration).color!),
          hex,
        );
        await tap('storefront-color-restore');
        await tap('storefront-color-apply');
        expect(repo.calls, hasLength(1));
        await tap('content-save');
        expect(repo.calls, hasLength(2));
        expect((repo.doc.json['appearance'] as Map)[field], isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('HEX controls reject invalid input and save blank as inherited', (
    tester,
  ) async {
    final repo = ContentRepo();
    await mount(tester, repo);
    final advanced = find.byKey(
      const Key('content-appearance.text_color-advanced'),
    );
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    final textColor = find.byWidgetPredicate(
      (widget) =>
          widget is TextFormField &&
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'content-appearance.text_color-',
          ),
    );
    await tester.ensureVisible(textColor);
    await tester.enterText(textColor, 'red');
    await tester.pumpAndSettle();
    tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(
      find.text('Enter # followed by six hexadecimal digits.'),
      findsOneWidget,
    );
    await tester.enterText(textColor, '#Aa00Ff');
    await tester.pumpAndSettle();
    tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(repo.calls.single.document.json['appearance'], {
      'text_color': '#aa00ff',
      'button_text_color': null,
    });
    await tester.ensureVisible(advanced);
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    await tester.ensureVisible(textColor);
    await tester.enterText(textColor, '');
    await tester.pumpAndSettle();
    tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(repo.calls.last.document.json['appearance'], {
      'text_color': null,
      'button_text_color': null,
    });
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'font choice saves through existing content and explicitly resets',
    (tester) async {
      final repo = ContentRepo();
      await mount(tester, repo);
      final font = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<String> &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'content-appearance.font_family-',
            ),
      );
      await tester.ensureVisible(font);
      tester.widget<DropdownButtonFormField<String>>(font).onChanged!(
        'alexandria',
      );
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.calls.single.document.json['appearance'], {
        'text_color': null,
        'button_text_color': null,
        'font_family': 'alexandria',
      });
      tester.widget<DropdownButtonFormField<String>>(font).onChanged!('');
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(
        (repo.calls.last.document.json['appearance'] as Map)['font_family'],
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'menu background selection and dim save without changing hero or font',
    (tester) async {
      final repo = ContentRepo();
      repo.doc = StorefrontContentDocument.fromJson(
        repo.doc.editableCopy()
          ..['appearance'] = {
            'text_color': '#fff4e6',
            'button_text_color': '#14120f',
            'font_family': 'alexandria',
          },
      );
      final hero = repo.doc.json['hero'];
      repo.mediaRows.add(
        StorefrontContentMediaRow.fromJson({
          'id': request,
          'source_bucket': 'menu-images',
          'source_key': 'synthetic/image.png',
          'variant': 'w960',
          'object_key': 'synthetic/w960.webp',
          'content_hash': 'a' * 64,
          'width': 960,
          'height': 640,
          'bytes': 123,
          'state': 'published',
          'published_at': '2026-10-22T00:00:00Z',
          'unpublished_at': null,
          'created_at': '2026-10-22T00:00:00Z',
          'in_use': [],
          'content_in_use': [
            {'kind': 'menu_background'},
          ],
        }),
      );
      await mount(tester, repo);
      final background = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButtonFormField<String> &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'content-appearance.menu_background_media_id-',
            ),
      );
      final dim = find.byKey(
        const Key('content-appearance.menu_background_dim'),
      );
      expect(tester.widget<Slider>(dim).value, 15);
      expect(tester.widget<Slider>(dim).onChanged, isNull);
      await tester.ensureVisible(background);
      tester.widget<DropdownButtonFormField<String>>(background).onChanged!(
        request,
      );
      await tester.pumpAndSettle();
      tester.widget<Slider>(dim).onChanged!(35);
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.calls.single.document.json['appearance'], {
        'text_color': '#fff4e6',
        'button_text_color': '#14120f',
        'font_family': 'alexandria',
        'menu_background_media_id': request,
        'menu_background_dim': 35,
      });
      expect(repo.calls.single.document.json['hero'], hero);
      expect(tester.widget<Slider>(dim).value, 35);
      final theme = _field('appearance.site_theme');
      tester.widget<DropdownButtonFormField<String>>(theme).onChanged!('light');
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(dim).onChanged, isNull);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const Key('content-menu-background-dim-reset')),
            )
            .onPressed,
        isNull,
      );
      tester.widget<DropdownButtonFormField<String>>(theme).onChanged!('dark');
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(dim).onChanged, isNotNull);
      expect(tester.widget<Slider>(dim).value, 35);
      tester
          .widget<TextButton>(
            find.byKey(const Key('content-menu-background-dim-reset')),
          )
          .onPressed!();
      tester.widget<DropdownButtonFormField<String>>(background).onChanged!('');
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      final cleared = repo.calls.last.document.json['appearance'] as Map;
      expect(cleared.containsKey('menu_background_media_id'), true);
      expect(cleared.containsKey('menu_background_dim'), true);
      expect(cleared['menu_background_media_id'], isNull);
      expect(cleared['menu_background_dim'], isNull);
      expect(cleared['font_family'], 'alexandria');
      expect(repo.calls.last.document.json['hero'], hero);
      expect(tester.takeException(), isNull);
    },
  );
  for (final status in [
    StorefrontContentReadStatus.unavailable,
    StorefrontContentReadStatus.denied,
  ]) {
    testWidgets(
      'failed content read does not fetch an unrelated catalog: $status',
      (tester) async {
        final repo = ContentRepo()..readStatus = status;
        final catalog = ContentCatalog();
        await mount(tester, repo, catalog: catalog);
        expect(catalog.branches, isEmpty);
        expect(repo.calls, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final locale in ['en', 'ar', 'he']) {
    testWidgets('complete translated warnings retain field paths in $locale', (
      tester,
    ) async {
      final repo = ContentRepo()
        ..warnings.addAll(const [
          StorefrontContentWarning('hero.item_id', 'relation_unavailable'),
          StorefrontContentWarning(
            'story.editorial_media_id',
            'media_unavailable',
          ),
          StorefrontContentWarning('hero.format', 'legacy_value_invalid'),
        ]);
      await mount(tester, repo, locale: locale);
      final expected = switch (locale) {
        'ar' => const [
          'ارتباط محفوظ غير متاح؛ راجع الحقل المعني. (hero.item_id)',
          'صورة محفوظة غير متاحة؛ راجع الحقل المعني. (story.editorial_media_id)',
          'تعذر استخدام قيمة قديمة؛ راجع الحقل المعني. (hero.format)',
        ],
        'he' => const [
          'קשר שמור אינו זמין; יש לבדוק את השדה. (hero.item_id)',
          'תמונה שמורה אינה זמינה; יש לבדוק את השדה. (story.editorial_media_id)',
          'לא ניתן להשתמש בערך ישן; יש לבדוק את השדה. (hero.format)',
        ],
        _ => const [
          'A saved relation is unavailable; review the affected field. (hero.item_id)',
          'A saved image is unavailable; review the affected field. (story.editorial_media_id)',
          'An older value could not be used; review the affected field. (hero.format)',
        ],
      };
      for (final message in expected) {
        expect(find.text(message), findsOneWidget);
      }
      expect(repo.calls, isEmpty);
      expect(tester.takeException(), isNull);
    });
    testWidgets('promo source candidates are not claimed published in $locale', (
      tester,
    ) async {
      final repo = ContentRepo();
      final doc = repo.doc.editableCopy();
      doc['promo'] = {
        'kicker': 'Merchant kicker',
        'title': 'Merchant promo',
        'body': 'Merchant body',
        'target': {'kind': 'item', 'item_id': item},
      };
      repo.doc = StorefrontContentDocument.fromJson(doc);
      await mount(tester, repo, locale: locale);
      final expected = switch (locale) {
        'ar' =>
          'الخيارات لها صورة أصلية محفوظة. يتحقق الحفظ من أهلية المنتج وتوفره وصورته المنشورة الحالية.',
        'he' =>
          'למועמדים יש תמונת מקור שמורה. השמירה מאמתת מוצר זמין ומתאים ואת תמונתו המפורסמת הנוכחית.',
        _ =>
          'Candidates have a saved source image. Save verifies an eligible available product and its currently published image.',
      };
      expect(find.text(expected), findsOneWidget);
      expect(repo.calls, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('target refusal explains eligibility without inventing a cause', (
    tester,
  ) async {
    final repo = ContentRepo()
      ..status = StorefrontContentWriteStatus.invalid
      ..invalidReason = 'target_invalid'
      ..invalidField = 'promo.target';
    await mount(tester, repo);
    await edit(tester, 'content-hero-headline', 'Edited headline');
    tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(repo.calls.length, 1);
    expect(
      find.text(
        'The selected relation is not eligible. A product promo needs an available product with its current image published; review the selection before saving.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('content-retry-save')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a retained save callback cannot act after scope disposal', (
    tester,
  ) async {
    final repo = ContentRepo();
    await mount(tester, repo);
    await edit(tester, 'content-hero-headline', 'Unsaved old restaurant');
    final save = tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!;
    await tester.pumpWidget(const SizedBox.shrink());
    save();
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('duplicate save callback starts exactly one logical request', (
    tester,
  ) async {
    final repo = ContentRepo();
    await mount(tester, repo);
    await edit(tester, 'content-hero-headline', 'One request');
    final save = tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!;
    save();
    save();
    await tester.pumpAndSettle();
    expect(repo.calls.length, 1);
    expect(tester.takeException(), isNull);
  });
  for (final locale in ['ar', 'he', 'en']) {
    testWidgets('$locale narrow large-text editor has no layout exception', (
      tester,
    ) async {
      final repo = ContentRepo();
      await mount(tester, repo, locale: locale, width: 390, textScale: 1.6);
      expect(find.byKey(const Key('content-save')), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(repo.calls, isEmpty);
    });
    testWidgets(
      '$locale complete real editor renders without overflow or invented content',
      (tester) async {
        final repo = ContentRepo();
        await mount(tester, repo, locale: locale);
        expect(
          find.byKey(const Key('storefront-content-editor')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('content-hero-headline')), findsOneWidget);
        expect(repo.calls, isEmpty);
        expect(tester.takeException(), isNull);
        expect(find.text('طَعْم رائع'), findsNWidgets(2));
      },
    );
  }
  testWidgets(
    'actual selection converts whole Arabic token and edits clear unsaved format',
    (tester) async {
      final repo = ContentRepo();
      await mount(tester, repo);
      final preview = tester.widget<TextField>(
        find.byKey(const Key('content-headline-selection')),
      );
      preview.controller!.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 5,
      );
      final action = tester
          .widget<TextButton>(find.byKey(const Key('content-highlight')))
          .onPressed!;
      action();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('content-format-offsets')), findsOneWidget);
      await edit(tester, 'content-hero-headline', 'عنوان جديد');
      expect(find.byKey(const Key('content-format-offsets')), findsNothing);
      expect(repo.calls, isEmpty);
    },
  );
  testWidgets('trim-changing headline preview requires explicit confirmation', (
    tester,
  ) async {
    final repo = ContentRepo();
    await mount(tester, repo);
    await edit(tester, 'content-hero-headline', '  Exact preview  ');
    final normalize = find.widgetWithText(
      TextButton,
      'Confirm exact headline preview',
    );
    tester.widget<TextButton>(normalize).onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('Exact preview'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('content-hero-headline')))
          .controller!
          .text,
      '  Exact preview  ',
    );
    tester.widget<TextButton>(normalize).onPressed!();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const Key('content-headline-selection')),
          )
          .controller!
          .text,
      'Exact preview',
    );
    expect(repo.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('non-BMP split is rejected and no save is sent', (tester) async {
    final repo = ContentRepo()
      ..doc = StorefrontContentDocument.fromJson(
        StorefrontContentDocument.defaults(headline: '🍔 טָעִים'),
      );
    await mount(tester, repo);
    tester
        .widget<TextField>(find.byKey(const Key('content-headline-selection')))
        .controller!
        .selection = const TextSelection(
      baseOffset: 1,
      extentOffset: 9,
    );
    tester
        .widget<TextButton>(find.byKey(const Key('content-highlight')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(
      find.text('Content is incomplete or invalid. Correct it before saving.'),
      findsOneWidget,
    );
    expect(repo.calls, isEmpty);
  });
  testWidgets(
    'save uses current global version and rereads confirmed content',
    (tester) async {
      final repo = ContentRepo();
      final catalog = ContentCatalog();
      await mount(tester, repo, catalog: catalog);
      await edit(tester, 'content-hero-headline', 'New headline');
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.calls.length, 1);
      expect(repo.calls.single.expectedVersion, 3);
      expect(repo.calls.single.expectedBranchId, branch);
      expect(repo.calls.single.document.json['hero_headline'], 'New headline');
      expect(find.text('Content saved and reread.'), findsOneWidget);
      expect(catalog.branches.every((id) => id == branch), true);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'unknown outcome freezes exact draft and explicit retry reuses original attempt',
    (tester) async {
      final repo = ContentRepo()
        ..status = StorefrontContentWriteStatus.uncertain;
      await mount(tester, repo);
      await edit(tester, 'content-hero-headline', 'Same identity');
      tester
          .widget<FilledButton>(find.byKey(const Key('content-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.calls.length, 1);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('content-hero-headline')))
            .enabled,
        false,
      );
      repo.status = StorefrontContentWriteStatus.ok;
      tester
          .widget<OutlinedButton>(find.byKey(const Key('content-retry-save')))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(repo.calls.length, 2);
      expect(identical(repo.calls.first, repo.calls.last), true);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('incomplete enabled promo stays local and cannot submit', (
    tester,
  ) async {
    final repo = ContentRepo();
    await mount(tester, repo);
    tester
        .widgetList<SwitchListTile>(find.byType(SwitchListTile))
        .first
        .onChanged!(true);
    await tester.pumpAndSettle();
    tester
        .widget<FilledButton>(find.byKey(const Key('content-save')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(
      find.text('Content is incomplete or invalid. Correct it before saving.'),
      findsOneWidget,
    );
  });
  testWidgets(
    'disabled or denied composition cannot send through captured callbacks',
    (tester) async {
      final repo = ContentRepo();
      await mount(tester, repo, enabled: false);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('content-save')))
            .onPressed,
        isNull,
      );
      expect(repo.calls, isEmpty);
      repo.readStatus = StorefrontContentReadStatus.denied;
      await tester.pumpWidget(const SizedBox.shrink());
      await mount(tester, repo);
      expect(find.byKey(const Key('content-save')), findsNothing);
      expect(repo.calls, isEmpty);
    },
  );
  testWidgets(
    'editorial publishing uses w960 existing recipe and never assigns Hero or saves content',
    (tester) async {
      final repo = ContentRepo();
      final invoker = PublisherInvoker();
      await mount(tester, repo, invoker: invoker);
      final source = tester.widget<DropdownButtonFormField<String>>(
        find.byKey(const ValueKey('content-source-1')),
      );
      source.onChanged!('logo');
      await tester.pumpAndSettle();
      final button = find.widgetWithText(
        TextButton,
        'Publish editorial derivative only',
      );
      tester.widget<TextButton>(button).onPressed!();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(invoker.calls.length, 1);
      expect(invoker.calls.single['slot'], 'hero');
      expect(invoker.calls.single['variant'], 'w960');
      expect(repo.calls, isEmpty);
      expect((repo.doc.json['hero'] as Map)['mode'], 'editorial');
      expect(tester.takeException(), isNull);
    },
  );
}
