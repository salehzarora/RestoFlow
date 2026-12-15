import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/src/admin/settings_directory.dart';
import 'package:restoflow_dashboard/src/admin/settings_topic.dart';
import 'package:restoflow_dashboard/src/branding/restaurant_logo_storage.dart';
import 'package:restoflow_dashboard/src/dashboard_shell.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_content_models.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_media_publisher.dart';
import 'package:restoflow_dashboard/src/online_orders/cashier_shift_ring_repository.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_profile_repository.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _org = '11111111-1111-4111-8111-111111111111';
const _restaurant = '22222222-2222-4222-8222-222222222222';
const _branch = '33333333-3333-4333-8333-333333333333';

// No upload, publish or signing call is expected while browsing settings.
class _NoUploads extends Fake
    implements RestaurantLogoStorage, StorefrontFunctionInvoker {}

class _Fixture
    implements SyncRpcTransport, RingOwnerAuthentication, MenuReadSource {
  @override
  Future<MenuSnapshot> load(MenuScope scope) async => const MenuSnapshot();
  @override
  String get subject => 'owner';
  final calls = <String>[];
  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add(function);
    if (function == 'list_storefront_welcome_videos_v1') {
      return {
        'ok': true,
        'entity': 'storefront_welcome_video',
        'media': <Object?>[],
      };
    }
    if (function == 'get_restaurant_receipt_logo') {
      return {
        'ok': true,
        'can_manage': true,
        'receipt_logo_version': 0,
        'receipt_logo_enabled': false,
        'receipt_logo_path': null,
      };
    }
    if (function == 'list_storefront_media' ||
        function == 'list_storefront_content_media_v2') {
      return {
        'ok': true,
        if (function == 'list_storefront_content_media_v2') ...{
          'entity': 'storefront_content_media',
          'version': 1,
        },
        'restaurant_id': _restaurant,
        'media_prefix': '0123456789abcdef0123456789abcdef',
        'media': <Object?>[],
      };
    }
    if (function == 'get_restaurant_storefront_content_v7') {
      final document = StorefrontContentDocument.defaults();
      document['appearance'] = {
        'text_color': null,
        'button_text_color': null,
        'welcome_media_type': null,
        'welcome_video_media_id': null,
      };
      return {
        'ok': true,
        'entity': storefrontContentEntity,
        'restaurant_id': _restaurant,
        'version': 1,
        'storefront_branch_id': _branch,
        'document': document,
        'warnings': <Object?>[],
      };
    }
    if (function == 'get_web_delivery_settings')
      return {
        'ok': true,
        'branch_id': _branch,
        'selected': true,
        'pickup_enabled': true,
        'published': true,
        'open_now': true,
      };
    if (function == 'list_org_structure')
      return {
        'ok': true,
        'organization': {
          'id': _org,
          'name': 'Sample',
          'default_currency': 'ILS',
        },
        'restaurants': [
          {
            'id': _restaurant,
            'name': 'مطعم تجريبي',
            'status': 'active',
            'branches': [
              {
                'id': _branch,
                'name': 'الفرع الرئيسي',
                'status': 'active',
                'timezone': 'Asia/Jerusalem',
              },
            ],
          },
        ],
      };
    if (function == SupabaseStorefrontProfileRepository.readFunction)
      return {
        'ok': true,
        'entity': 'restaurant_storefront_profile',
        'restaurant_id': _restaurant,
        'exists': true,
        'version': 1,
        'profile': {
          'restaurant_id': _restaurant,
          'storefront_branch_id': _branch,
          'slug': 'sample-restaurant',
          'display_name': 'مطعم تجريبي',
          'primary_color': '#13322a',
          'accent_color': '#e07b2c',
          'visual_preset': 'dark',
          'locale_default': 'ar',
          'card_mode': 'list',
          'motion': 'full',
          'pickup_enabled': true,
          'is_published': true,
          'version': 1,
          'opening_hours': {
            'weekly': [
              for (final i in [0, 2, 3, 4, 5, 6])
                {
                  'dow': i,
                  'open': '11:00',
                  'close': i == 5 ? '01:00' : '23:00',
                },
            ],
            'exceptions': <Object?>[],
          },
        },
        'derived': {
          'timezone': 'Asia/Jerusalem',
          'currency_code': 'ILS',
          'tax': null,
          'publish_ready': true,
          'publish_blockers': <String>[],
          'media_prefix': '0123456789abcdef0123456789abcdef',
        },
      };
    throw const SyncTransportException(
      SyncTransportErrorKind.transient,
      code: '503',
      message: 'offline fixture',
    );
  }
}

Widget _shell(_Fixture repo) => ProviderScope(
  overrides: [
    runtimeConfigProvider.overrideWithValue(
      RuntimeConfig.test(isDemoMode: false),
    ),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar'),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    theme: restoflowLightBrandTheme(),
    home: DashboardShell(
      membership: const MembershipContext(
        id: 'owner',
        organizationId: _org,
        organizationName: 'مطعم تجريبي',
        restaurantId: _restaurant,
        restaurantName: 'مطعم تجريبي',
        branchId: _branch,
        branchName: 'الفرع الرئيسي',
        role: MembershipRole.restaurantOwner,
        status: 'active',
      ),
      currencyCode: 'ILS',
      onSignOut: () async {},
      reportsTransport: repo,
      storefrontEditorEnabled: true,
      menuReadSource: repo,
      brandingLogoStorage: _NoUploads(),
      storefrontFunctionInvoker: _NoUploads(),
      ringOwnerAuthentication: repo,
    ),
  ),
);

Future<void> _tap(WidgetTester tester, String key) async {
  final button = find.byKey(Key(key));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

const _evidence = String.fromEnvironment('SETTINGS_PREVIEW_DIR');
const _previewKey = Key('settings-preview');

Future<void> _fonts() async {
  final font = FontLoader('Roboto');
  for (final file in ['segoeui.ttf', 'segoeuib.ttf']) {
    font.addFont(
      Future.value(
        ByteData.sublistView(
          await File('C:/Windows/Fonts/$file').readAsBytes(),
        ),
      ),
    );
  }
  await font.load();
  final sdk = Platform.environment['FLUTTER_ROOT'];
  if (sdk != null) {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      Future.value(
        ByteData.sublistView(
          await File(
            '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytes(),
        ),
      ),
    );
    await icons.load();
  }
}

Future<void> _capture(WidgetTester tester, String page) async {
  if (_evidence.isEmpty) return;
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_previewKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '$_evidence/$page.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  if (_evidence.isNotEmpty) setUpAll(_fonts);
  testWidgets(
    'The real RTL shell preserves its rail and protects drafts when leaving settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _Fixture();
      await tester.pumpWidget(
        RepaintBoundary(key: _previewKey, child: _shell(repo)),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'dashboard-nav-9');
      final rail = find.byKey(const Key('dashboard-side-rail'));
      final body = find.byKey(const Key('settings-page-white'));
      expect(
        tester.getTopRight(body).dx,
        lessThanOrEqualTo(tester.getTopLeft(rail).dx),
      );
      expect(tester.widget<Material>(body).color, Colors.white);
      for (final group in SettingsGroup.values) {
        expect(find.byKey(Key('settings-group-${group.name}')), findsOneWidget);
      }
      expect(find.byKey(const Key('settings-topic-orders')), findsOneWidget);
      expect(find.byKey(const Key('settings-topic-delivery')), findsOneWidget);
      expect(find.byKey(const Key('storefront-section')), findsNothing);
      expect(find.textContaining('التوصيل متاح الآن'), findsOneWidget);
      if (_evidence.isNotEmpty) {
        final ctx = tester.element(rail);
        await tester.runAsync(() async {
          for (final provider
              in tester
                  .widgetList<Image>(
                    find.descendant(of: rail, matching: find.byType(Image)),
                  )
                  .map((w) => w.image)) {
            await precacheImage(provider, ctx);
          }
        });
        await tester.pump();
      }
      await _capture(tester, 'overview');
      await _tap(tester, 'settings-quick-hours');
      expect(find.byKey(const Key('storefront-hours')), findsOneWidget);
      await _capture(tester, 'hours');
      await _tap(tester, 'storefront-hours-switch-1');
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      await _tap(tester, 'dashboard-nav-0');
      await _tap(tester, 'settings-stay');
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      await _tap(tester, 'settings-quick-colors');
      await _tap(tester, 'settings-discard');
      expect(find.byKey(const Key('storefront-hours')), findsNothing);
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      expect(
        find.byKey(const Key('storefront-appearance-grid')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('content-group-appearance')), findsOneWidget);
      await _capture(tester, 'colors');
      // The last row can be below the fold. The next shortcut must open
      // the media controls at the top, with tappable tab hit targets.
      final colorSave = find.byKey(const Key('content-save'));
      await tester.ensureVisible(colorSave);
      await tester.pumpAndSettle();
      expect(colorSave.hitTestable(), findsOneWidget);
      await _tap(tester, 'settings-quick-media');
      void expectMediaTab(String tab) {
        final hint = find.byKey(const Key('settings-site-media-hint'));
        expect(hint, findsOneWidget);
        // On wide screens keep the banner controls and their popup options
        // clear of the bottom edge by sharing the title row.
        expect(
          tester.getCenter(hint).dy,
          closeTo(
            tester.getCenter(find.byKey(const Key('settings-site-title'))).dy,
            1,
          ),
        );
        final chip = find.byKey(Key('content-tab-$tab'));
        expect(chip.hitTestable(), findsOneWidget);
        expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      }

      expectMediaTab('websiteLogo');
      await _capture(tester, 'media');
      final backgroundTab = find.byKey(
        const Key('content-tab-backgroundAndScene'),
      );
      expect(backgroundTab.hitTestable(), findsOneWidget);
      await tester.tap(backgroundTab);
      await tester.pumpAndSettle();
      expectMediaTab('backgroundAndScene');

      await _tap(tester, 'settings-back');
      await _tap(tester, 'settings-topic-welcome');
      expectMediaTab('welcomePageTitle');
      if (kIsWeb) {
        expect(
          tester
              .widget<OutlinedButton>(
                find.byKey(const Key('welcome-image-upload-pick')),
              )
              .enabled,
          isTrue,
        );
      }
      await _tap(tester, 'settings-back');
      await _tap(tester, 'settings-topic-banner');
      expectMediaTab('menuBannerTitle');
      await _tap(tester, 'settings-quick-media');
      expectMediaTab('websiteLogo');
      await _tap(tester, 'settings-quick-logo');
      expect(find.byKey(const Key('branding-pick')), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('branding-pick')))
            .enabled,
        kIsWeb,
      );
      await _capture(tester, 'receipt');
      expect(
        repo.calls.where(
          (s) => s.startsWith('update_') || s.startsWith('set_'),
        ),
        isEmpty,
      );
    },
  );
  test('Branch hints and search no longer offer a receipt prefix', () {
    for (final query in ['بادئة الإيصال', 'קידומת קבלה', 'receipt prefix']) {
      expect(SettingsTopic.branch.matches(query), isFalse);
    }
  });

  for (final locale in ['ar', 'he', 'en']) {
    testWidgets(
      'Settings navigation, narrow screens, search and keyboard [$locale]',
      (tester) async {
        tester.view.physicalSize = const Size(840, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: restoflowLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            theme: restoflowLightBrandTheme(),
            home: Scaffold(
              body: SettingsDirectory(
                pages: {
                  for (final item in SettingsTopic.values)
                    item: (_) => Text(item.name, key: const Key('editor')),
                },
                beforeLeave: () async => true,
                branchName:
                    'فرع طويل لاختبار التفاف الكلمات على الشاشات الصغيرة',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final size in [
          const Size(840, 720),
          const Size(320, 640),
          const Size(385, 700),
        ]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          for (final topic in ['hours', 'media', 'colors', 'logo']) {
            await _tap(tester, 'settings-quick-$topic');
            expect(
              tester.widget<Text>(find.byKey(const Key('editor'))).data,
              topic,
            );
            expect(tester.takeException(), isNull);
          }
          await _tap(tester, 'settings-back');
        }
        tester.view.physicalSize = const Size(845, 700);
        await tester.pumpAndSettle();
        final search = find.byKey(const Key('settings-search'));
        await _tap(tester, 'settings-group-site');
        final privacy = find.byKey(const Key('settings-topic-privacy'));
        expect(privacy, findsNothing);
        await _tap(tester, 'settings-site-advanced');
        expect(privacy, findsOneWidget);
        await _tap(tester, 'settings-site-advanced');
        expect(privacy, findsNothing);
        await tester.enterText(search, switch (locale) {
          'ar' => 'فهرسة',
          'he' => 'פרטיות',
          _ => 'SEO',
        });
        await tester.pumpAndSettle();
        expect(privacy, findsOneWidget);
        expect(find.byKey(const Key('settings-site-advanced')), findsNothing);
        await _tap(tester, 'settings-topic-privacy');
        expect(
          tester.widget<Text>(find.byKey(const Key('editor'))).data,
          'privacy',
        );
        await tester.enterText(search, 'واتس اب');
        tester.view.physicalSize = const Size(845, 330);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('settings-topic-whatsapp')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('settings-topic-delivery')), findsNothing);
        expect(tester.testTextInput.isVisible, isTrue);
        await _tap(tester, 'settings-topic-whatsapp');
        expect(
          tester.widget<Text>(find.byKey(const Key('editor'))).data,
          'whatsapp',
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
