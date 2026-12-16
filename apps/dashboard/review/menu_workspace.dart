// Local, disposable Dashboard review. No auth, RPC or persistent database.
// From apps/dashboard: flutter build web --no-pub --no-web-resources-cdn
// --pwa-strategy=none -t review/menu_workspace.dart -o build/menu-review
// Optional: copy {burger,platter,fries-cup}-source.webp from the repository's
// PR380-quality-review/cutouts into build/menu-review/assets before serving.
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_editor.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_gateway.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_processor.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _Images extends FakeMenuImageStorage implements ProductCutoutGateway {
  final files = <String, (Uint8List, String)>{};
  final selected = <String, ProductCutoutCandidate>{};
  @override
  Future<MenuImageUpload> upload({
    required String objectKey,
    required List<int> bytes,
    required String mimeType,
  }) async {
    files[objectKey] = (Uint8List.fromList(bytes), mimeType);
    return MenuImageUpload(objectKey: objectKey);
  }

  @override
  Future<Uri> createSignedUrl(
    String objectKey, {
    Duration expiresIn = const Duration(minutes: 30),
  }) async {
    final img = files[objectKey]!;
    return Uri.dataFromBytes(img.$1, mimeType: img.$2);
  }

  @override
  Future<ProductCutoutOriginal> loadOriginal(
    MenuItem item, {
    bool includeSelectedCutout = false,
  }) async {
    final key = item.imagePath!;
    final img = files[key]!;
    return ProductCutoutOriginal(
      bytes: img.$1,
      mimeType: img.$2,
      sourceKey: key,
      sourceGeneration: 'local-$key',
      selectedOriginal: !selected.containsKey(key),
      selectedDerivativeId: selected.containsKey(key) ? 'local' : null,
      selectedCutout: includeSelectedCutout ? selected[key] : null,
    );
  }

  @override
  Future<ProductCutoutPublishResult> prepareDetailOriginal({
    required MenuItem item,
    required ProductCutoutOriginal original,
    required String requestId,
  }) async =>
      const ProductCutoutPublishResult(ProductCutoutPublishStatus.published);
  @override
  Future<ProductCutoutPublishResult> publish({
    required MenuItem item,
    required ProductCutoutOriginal original,
    required String requestId,
    Uint8List? candidateBytes,
    String? candidateMimeType,
  }) async {
    if (candidateBytes == null) {
      selected.remove(original.sourceKey);
    } else {
      final codec = await ui.instantiateImageCodec(candidateBytes);
      final frame = await codec.getNextFrame();
      selected[original.sourceKey] = ProductCutoutCandidate(
        bytes: candidateBytes,
        mimeType: candidateMimeType!,
        width: frame.image.width,
        height: frame.image.height,
      );
      frame.image.dispose();
      codec.dispose();
    }
    return const ProductCutoutPublishResult(
      ProductCutoutPublishStatus.published,
    );
  }
}

const _org = 'preview-organization', _rest = 'preview-restaurant';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final images = _Images();
  final categories = <MenuCategory>[],
      items = <MenuItem>[],
      groups = <Modifier>[],
      choices = <ModifierOption>[];
  for (final branch in ['first', 'second']) {
    String id(String s) => '$branch-$s';
    const names = ['وجبات البرجر', 'المقبلات', 'المشروبات', 'حلويات'];
    for (final (n, cat) in names.indexed) {
      categories.add(
        MenuCategory(
          id: id('cat$n'),
          organizationId: _org,
          restaurantId: _rest,
          branchId: branch,
          name: cat,
          displayOrder: n,
          isActive: true,
        ),
      );
    }
    for (final (n, (title, cat, price, photo)) in [
      ('كلاسيك برجر', 0, 4000, 'burger'),
      ('مكسيكاني برجر', 0, 4700, 'burger'),
      ('طبق مقبلات', 1, 3500, 'platter'),
      ('بطاطا مقرمشة', 1, 1600, 'fries-cup'),
      ('حلقات البصل', 1, 1800, ''),
      ('آيس لاتيه', 2, 1800, ''),
      ('ميلك شيك فراولة', 2, 2400, ''),
      ('وافل بلجيكي', 3, 3000, ''),
    ].indexed) {
      final item = id('item$n');
      String? photoPath;
      if (photo.isNotEmpty) {
        try {
          final data = await rootBundle.load('$photo-source.webp');
          photoPath = buildMenuImageObjectKey(
            organizationId: _org,
            restaurantId: _rest,
            branchId: branch,
            menuItemId: item,
            imageId: photo,
            extension: 'webp',
          );
          images.files[photoPath] = (
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            'image/webp',
          );
        } catch (_) {
          photoPath = null;
        }
      }
      items.add(
        MenuItem(
          defaultStationId: null,
          id: item,
          organizationId: _org,
          restaurantId: _rest,
          branchId: branch,
          menuCategoryId: id('cat$cat'),
          name: title,
          basePriceMinor: price + (branch == 'first' ? 0 : 200),
          currencyCode: 'ILS',
          displayOrder: n,
          isActive: n != 7,
          imagePath: photoPath,
          availability: n == 4 ? 'unavailable' : 'available',
          availabilityReason: n == 4 ? 'sold_out' : null,
          tags: n == 0
              ? ['popular']
              : n == 1
              ? ['spicy']
              : n == 2
              ? ['vegetarian']
              : [],
          description: n == 0 ? 'لحم مشوي، جبنة وخضار طازجة' : null,
        ),
      );
      void add(
        String name,
        List<(String, int)> options, {
        bool single = false,
        int min = 0,
      }) {
        final gid = '$item-${groups.length}';
        groups.add(
          Modifier(
            id: gid,
            organizationId: _org,
            restaurantId: _rest,
            branchId: branch,
            menuItemId: item,
            name: name,
            selectionType: single ? 'single' : 'multiple',
            minSelect: single ? 1 : min,
            maxSelect: single ? 1 : null,
            isRequired: single || min > 0,
            displayOrder: groups.length,
            isActive: true,
            allowQuantity: !single,
            maxQuantity: single ? null : 3,
          ),
        );
        for (final (k, (name, delta)) in options.indexed) {
          choices.add(
            ModifierOption(
              id: '$gid-$k',
              organizationId: _org,
              restaurantId: _rest,
              branchId: branch,
              modifierId: gid,
              name: name,
              priceDeltaMinor: delta,
              displayOrder: k,
              isActive: true,
            ),
          );
        }
      }

      if (n < 2) {
        add('الحجم', [
          ('١٢٠ غرام', 0),
          ('٢٤٠ غرام', 1500),
          ('٣٦٠ غرام', 2500),
        ], single: true);
        add('إضافات البرجر', [
          ('جبنة', 300),
          ('بصل مكرمل', 400),
          ('هالبينو', 200),
        ]);
      }
      if (n == 3) add('الصوصات', [('ثوم', 0)], min: branch == 'first' ? 2 : 1);
      if (cat == 2) add('إضافات المشروب', [('كراميل', 200), ('كريمة', 300)]);
    }
  }
  runApp(
    _Preview(
      images,
      InMemoryMenuStore(
        categories: categories,
        items: items,
        modifiers: groups,
        modifierOptions: choices,
      ),
    ),
  );
}

class _Preview extends StatefulWidget {
  const _Preview(this.images, this.store);
  final _Images images;
  final InMemoryMenuStore store;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  String branch = 'first', lang = 'ar';
  var screen = GlobalKey<MenuManagementScreenState>();
  @override
  Widget build(BuildContext context) {
    final scope = MenuScope(
      organizationId: _org,
      restaurantId: _rest,
      branchId: branch,
      currencyCode: 'ILS',
    );
    const branches = {'first': 'كفرمندا', 'second': 'فرع تجريبي ٢'};
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(lang),
      theme: restoflowLightBrandTheme(),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(
        body: Column(
          children: [
            ColoredBox(
              color: const Color(0xff102f32),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        switch (lang) {
                          'ar' =>
                            'BIZBOT  ·  معاينة محلية فقط  ·  تُصفّر عند التحديث',
                          'he' => 'BIZBOT · תצוגה מקומית · איפוס ברענון',
                          _ => 'BIZBOT · Local preview · Reload to reset',
                        },
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    DropdownButton<String>(
                      value: lang,
                      dropdownColor: const Color(0xff102f32),
                      style: const TextStyle(color: Colors.white),
                      items: [
                        for (final l in ['ar', 'he', 'en'])
                          DropdownMenuItem(
                            value: l,
                            child: Text(l.toUpperCase()),
                          ),
                      ],
                      onChanged: (v) => setState(() => lang = v!),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ProviderScope(
                key: ValueKey(branch),
                overrides: menuFeatureOverrides(
                  scope: scope,
                  readSource: widget.store,
                  writer: widget.store,
                  imageStorage: MenuImageStorageConfig(
                    storage: widget.images,
                    isDemo: true,
                    editorExtension: (context, item) => ProductCutoutEditor(
                      key: ValueKey(item.id),
                      item: item,
                      gateway: widget.images,
                      removalEnabled: true,
                    ),
                  ),
                ),
                child: MenuManagementScreen(
                  key: screen,
                  branchName: branches[branch],
                  branches: branches,
                  onBranchChanged: (b) {
                    if (b != branch)
                      setState(() {
                        branch = b;
                        screen = GlobalKey<MenuManagementScreenState>();
                      });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
