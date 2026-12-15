import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/src/admin/real_admin_views.dart';
import 'package:restoflow_dashboard/src/admin/settings_topic.dart';
import 'package:restoflow_dashboard/src/branding/restaurant_logo_section.dart';
import 'package:restoflow_dashboard/src/admin/supabase_settings_repository.dart';
import 'package:restoflow_dashboard/src/admin/timezone_catalog.dart';
import 'package:restoflow_dashboard/src/storefront/opening_hours_editor.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_copy.dart';
import 'helpers/storefront_settings_groups.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_color_picker.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_content_repository.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_featured_items.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_media_repository.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_media_publisher.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_media_slot.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_models.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_profile_repository.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_section.dart';
import 'package:restoflow_dashboard/src/storefront/storefront_sources.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'storefront_content_section_test.dart' as content_fixture;

/// STOREFRONT-PUBLISH-001 — the Settings "Storefront" card: read before edit,
/// the confirmed create with a PERMANENT slug, changed-keys-only CAS saves,
/// conflict reloads, the server's blockers and published state (never
/// optimistic), the typed refusals, and no ordering/delivery control.
const _rest = '22222222-2222-4222-8222-222222222222';
const _branchA = '33333333-3333-4333-8333-333333333333';
const _branchB = '44444444-4444-4444-8444-444444444444';
const _retryId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
const _featuredOne = '00000000-0000-0000-0000-00000000f001';
const _featuredTwo = '00000000-0000-0000-0000-00000000f002';

class _FeaturedCatalog implements StorefrontFeaturedCatalog {
  _FeaturedCatalog({
    this.options = const [
      StorefrontFeaturedOption(
        id: _featuredOne,
        name: 'Stored product one',
        categoryName: 'Food',
      ),
      StorefrontFeaturedOption(
        id: _featuredTwo,
        name: 'Stored product two',
        categoryName: 'Food',
      ),
    ],
  });
  List<StorefrontFeaturedOption>? options;
  Completer<List<StorefrontFeaturedOption>?>? next;
  final List<String> branches = [];
  @override
  Future<List<StorefrontFeaturedOption>?> load(
    String storefrontBranchId,
  ) async {
    branches.add(storefrontBranchId);
    final pending = next;
    next = null;
    if (pending != null) return pending.future;
    return options;
  }
}

class _FeaturedRepo extends _FakeProfileRepo
    implements StorefrontFeaturedItemsRepository {
  _FeaturedRepo({List<String> ids = const [], String branch = _branchA})
    : super(
        profile: {
          ..._profileJson(),
          'featured_item_ids': ids,
          'storefront_branch_id': branch,
        },
      );
  final List<_Save> featuredSaves = [];
  final List<StorefrontWriteResult> results = [];
  Completer<StorefrontWriteResult>? pending;
  int blockedMutations = 0;
  @override
  Future<StorefrontWriteResult> saveFeaturedItems({
    required int expectedVersion,
    required List<String> itemIds,
    String? requestId,
  }) async {
    featuredSaves.add(
      _Save(expectedVersion, {'featured_item_ids': itemIds}, requestId),
    );
    // A misbehaving seam cannot mutate the retained UI pending body.
    try {
      itemIds.add(_featuredTwo);
    } on UnsupportedError {
      blockedMutations++;
    }
    if (pending != null) return pending!.future;
    if (results.isNotEmpty) return results.removeAt(0);
    profile!['featured_item_ids'] = List.of(itemIds)..sort();
    profile!['version'] = expectedVersion + 1;
    return StorefrontWriteResult(
      StorefrontWriteStatus.ok,
      requestId: requestId,
      version: expectedVersion + 1,
    );
  }
}

Map<String, Object?> _profileJson({
  String displayName = 'Cafe Roma',
  bool published = false,
  int version = 1,
  Map<String, Object?> openingHours = const {
    'weekly': <Object?>[],
    'exceptions': <Object?>[],
  },
}) => {
  'restaurant_id': _rest,
  'storefront_branch_id': _branchA,
  'slug': 'cafe-roma',
  'display_name': displayName,
  'tagline': null,
  'public_city': null,
  'public_address': null,
  'public_phone': null,
  'primary_color': '#13322a',
  'accent_color': '#e07b2c',
  'visual_preset': 'dark',
  'locale_default': 'ar',
  'card_mode': 'list',
  'motion': 'full',
  'pickup_enabled': true,
  'paused_until': null,
  'pause_reason': null,
  'opening_hours': openingHours,
  'logo_media_id': null,
  'hero_media_id': null,
  'is_published': published,
  'version': version,
};

StorefrontProfileRead _readOf(
  Map<String, Object?>? profile, {
  List<String> blockers = const [],
  String? timezone = 'Asia/Jerusalem',
}) => StorefrontProfileRead.ok(
  exists: profile != null,
  version: profile == null ? 0 : profile['version']! as int,
  profile: profile == null ? null : StorefrontProfile.fromJson(profile),
  derived: StorefrontDerived.fromJson({
    'timezone': timezone,
    'currency_code': 'ILS',
    'tax': null,
    'publish_ready': blockers.isEmpty,
    'publish_blockers': blockers,
    'media_prefix': 'prefix0',
  }),
);

class _Save {
  const _Save(this.expectedVersion, this.patch, this.requestId);

  final int expectedVersion;
  final Map<String, Object?> patch;
  final String? requestId;
}

/// A tiny in-memory stand-in for the CAS writer: a matching version applies
/// the patch and bumps the version; a stale one conflicts. Scripted
/// [saveOverrides] / [readOverrides] are answered first (without applying).
class _FakeProfileRepo implements StorefrontProfileRepository {
  _FakeProfileRepo({
    Map<String, Object?>? profile,
    this.blockers = const [],
    this.timezone = 'Asia/Jerusalem',
  }) : profile = profile == null ? null : Map.of(profile);

  Map<String, Object?>? profile;
  List<String> blockers;

  /// `derived.timezone` of the SAVED branch.
  String? timezone;
  final List<StorefrontProfileRead> readOverrides = [];
  final List<StorefrontWriteResult> saveOverrides = [];
  final List<_Save> saves = [];
  int reads = 0;

  @override
  Future<StorefrontProfileRead> read() async {
    reads++;
    if (readOverrides.isNotEmpty) return readOverrides.removeAt(0);
    return _readOf(profile, blockers: blockers, timezone: timezone);
  }

  @override
  Future<StorefrontWriteResult> save({
    required int expectedVersion,
    required Map<String, Object?> patch,
    String? requestId,
  }) async {
    saves.add(_Save(expectedVersion, Map.of(patch), requestId));
    final id =
        requestId ??
        'aaaaaaaa-aaaa-4aaa-8aaa-${'${saves.length}'.padLeft(12, '0')}';
    if (saveOverrides.isNotEmpty) return saveOverrides.removeAt(0);
    final current = profile?['version'] as int? ?? 0;
    if (current != expectedVersion) {
      return StorefrontWriteResult(
        StorefrontWriteStatus.conflict,
        requestId: id,
        version: current,
      );
    }
    final next = profile == null
        ? _profileJson(version: 0)
        : Map<String, Object?>.of(profile!);
    patch.forEach((k, v) => next[k] = v);
    next['version'] = current + 1;
    profile = next;
    return StorefrontWriteResult(
      StorefrontWriteStatus.ok,
      requestId: id,
      version: current + 1,
    );
  }
}

class _HomeProfileRepo extends _FakeProfileRepo
    implements StorefrontHomeContentRepository {
  _HomeProfileRepo({Map<String, Object?>? content})
    : super(
        profile: {
          ..._profileJson(),
          'hero_headline': null,
          'hero_subline': null,
          'announcement_text': null,
          ...?content,
        },
      );

  final List<_Save> homeSaves = [];
  final List<StorefrontWriteResult> homeResults = [];
  Completer<StorefrontWriteResult>? pending;

  @override
  Future<StorefrontWriteResult> saveHomeContent({
    required int expectedVersion,
    required Map<String, Object?> content,
    String? requestId,
  }) async {
    homeSaves.add(_Save(expectedVersion, Map.of(content), requestId));
    if (pending != null) return pending!.future;
    if (homeResults.isNotEmpty) return homeResults.removeAt(0);
    final version = profile!['version']! as int;
    if (version != expectedVersion) {
      return StorefrontWriteResult(
        StorefrontWriteStatus.conflict,
        requestId: requestId,
        version: version,
      );
    }
    for (final e in content.entries) {
      final value = e.value as String?;
      profile![e.key] = value == null || value.trim().isEmpty
          ? null
          : value.trim();
    }
    profile!['version'] = version + 1;
    return StorefrontWriteResult(
      StorefrontWriteStatus.ok,
      requestId: requestId,
      version: version + 1,
    );
  }
}

class _GatedWriteRepo extends _FakeProfileRepo {
  _GatedWriteRepo({required super.profile});
  final gate = Completer<void>();
  @override
  Future<StorefrontWriteResult> save({
    required int expectedVersion,
    required Map<String, Object?> patch,
    String? requestId,
  }) async {
    final result = await super.save(
      expectedVersion: expectedVersion,
      patch: patch,
      requestId: requestId,
    );
    await gate.future;
    return result;
  }
}

class _FakeMediaRepo implements StorefrontMediaRepository {
  int lists = 0;

  @override
  Future<StorefrontMediaList> list() async {
    lists++;
    return const StorefrontMediaList.ok(
      mediaPrefix: 'prefix0',
      media: <StorefrontMediaRow>[],
    );
  }

  @override
  Future<StorefrontMediaActionResult> retract(
    String mediaId, {
    String? requestId,
  }) => throw StateError('not used here');

  @override
  Future<StorefrontMediaActionResult> cancel(
    String mediaId, {
    String? requestId,
  }) => throw StateError('not used here');
}

class _FakeBranches implements StorefrontBranchSource {
  @override
  Future<List<StorefrontBranchOption>?> list() async => const [
    StorefrontBranchOption(
      id: _branchA,
      name: 'Downtown',
      timezone: 'Asia/Jerusalem',
    ),
    StorefrontBranchOption(id: _branchB, name: 'Harbor'),
  ];
}

/// Branch A has its OWN zone; branch B has none, so the server would use the
/// restaurant's zone for it.
class _ZonedBranches implements StorefrontBranchSource {
  @override
  Future<List<StorefrontBranchOption>?> list() async => const [
    StorefrontBranchOption(
      id: _branchA,
      name: 'Downtown',
      timezone: 'Europe/London',
      restaurantTimezone: 'Asia/Jerusalem',
    ),
    StorefrontBranchOption(
      id: _branchB,
      name: 'Harbor',
      restaurantTimezone: 'Asia/Jerusalem',
    ),
  ];
}

class _FakeSources implements StorefrontSourceCatalog {
  @override
  Future<StorefrontSourceOptions> load() async =>
      const StorefrontSourceOptions();
}

Future<AppLocalizations> _l10n([String code = 'en']) =>
    AppLocalizations.delegate.load(Locale(code));

StorefrontEditorSeams _seams(
  StorefrontProfileRepository repo, {
  String identity = 'm-1|org-1|$_rest|manager',
  StorefrontBranchSource? branches,
  StorefrontFeaturedCatalog? featuredCatalog,
  content_fixture.ContentRepo? content,
}) => StorefrontEditorSeams(
  scopeIdentity: identity,
  profileRepository: repo,
  mediaRepository: _FakeMediaRepo(),
  branchSource: branches ?? _FakeBranches(),
  sourceCatalog: _FakeSources(),
  featuredCatalog: featuredCatalog,
  contentRepository: content,
  contentCatalog: content == null ? null : content_fixture.ContentCatalog(),
);

/// Branch B is SUSPENDED (as `list_org_structure` serves it).
class _SuspendedBranches implements StorefrontBranchSource {
  @override
  Future<List<StorefrontBranchOption>?> list() async => const [
    StorefrontBranchOption(
      id: _branchA,
      name: 'Downtown',
      timezone: 'Asia/Jerusalem',
      status: 'active',
    ),
    StorefrontBranchOption(id: _branchB, name: 'Harbor', status: 'suspended'),
  ];
}

/// A profile read that waits for [gate] (an identity switch while it is in
/// flight must never land in the new editor).
class _GatedRepo extends _FakeProfileRepo {
  _GatedRepo({super.profile});

  final Completer<void> gate = Completer<void>();

  @override
  Future<StorefrontProfileRead> read() async {
    await gate.future;
    return super.read();
  }
}

/// Keeps the owner-only business settings available in the real directory.
class _FakeSettings implements SettingsRepository {
  @override
  Future<SettingsPrefill?> readPrefill() async => null;

  @override
  Future<List<TimezoneOption>> loadTimezones() async => const [
    TimezoneOption(id: 'Asia/Jerusalem', offsetMinutes: 180),
  ];

  @override
  Future<SettingsWrite> saveBranch({
    required String? name,
    String? receiptPrefix,
    String? timezone,
  }) => throw StateError('not used here');

  @override
  Future<SettingsWrite> saveRestaurant({required String name}) =>
      throw StateError('not used here');

  @override
  Future<SettingsWrite> saveOperatingCurrency({required String currencyCode}) =>
      throw StateError('not used here');
}

Future<void> _pump(
  WidgetTester tester,
  Widget section, {
  String locale = 'en',
  bool settle = true,
  bool openGroups = true,
}) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      locale: Locale(locale),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: section,
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }
  if (openGroups) await openStorefrontSettingsGroups(tester);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await openStorefrontSettingsGroups(tester);
  await _tapInSettings(tester, finder);
}

Future<void> _tapInSettings(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterColor(WidgetTester tester, String role, String hex) async {
  final field = find.byKey(Key('storefront-$role-color'));
  if (field.evaluate().isEmpty) {
    await _tap(tester, find.byKey(Key('storefront-$role-color-advanced')));
  }
  await tester.enterText(field, hex);
}

Future<void> _choose(WidgetTester tester, Key dropdown, String label) async {
  await _tap(tester, find.byKey(dropdown));
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester, Key key) {
  final w = tester.widget(find.byKey(key));
  if (w is ButtonStyleButton) return w.onPressed != null;
  throw StateError('not a button: $w');
}

/// DASH-V-2: a PUBLISHED card shows [status] (never the clean "Published."
/// and never a "public" claim) AND the availability note right under it.
void _expectPublishedWithNote(
  WidgetTester tester,
  AppLocalizations l10n, {
  required String status,
  required String reason,
}) {
  final statusFinder = find.byKey(const Key('storefront-published-status'));
  final note = find.byKey(const Key('storefront-availability-note'));
  expect(tester.widget<Text>(statusFinder).data, status, reason: reason);
  expect(status, isNot(l10n.storefrontPublishedStatus), reason: reason);
  expect(status.toLowerCase(), isNot(contains('public')), reason: reason);
  expect(find.text(l10n.storefrontPublishedStatus), findsNothing);
  expect(find.text(l10n.storefrontUnpublishedStatus), findsNothing);
  expect(note, findsOneWidget, reason: reason);
  expect(
    tester.widget<Text>(note).data,
    l10n.storefrontPublishedAvailabilityNote,
    reason: reason,
  );
  expect(
    tester.getTopLeft(note).dy,
    greaterThan(tester.getTopLeft(statusFinder).dy),
    reason: '$reason: the note sits under the status',
  );
}

void main() {
  testWidgets('folding profile details preserves the draft and stored locale', (
    tester,
  ) async {
    final repo = _FakeProfileRepo(
      profile: {
        ..._profileJson(),
        'locale_default': 'he',
        'visual_preset': 'light',
      },
    );
    await _pump(
      tester,
      StorefrontSection(seams: _seams(repo)),
      openGroups: false,
    );
    expect(
      find.byKey(const ValueKey('storefront-primary-color-control')),
      findsNothing,
    );
    expect(
      find.byKey(
        const ValueKey('storefront-primary-color-control'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('storefront-locale'), skipOffstage: false),
      findsNothing,
    );
    expect(
      find.byKey(const Key('storefront-visual-preset'), skipOffstage: false),
      findsNothing,
    );
    final field = find.byKey(const Key('storefront-tagline'));
    await tester.enterText(field, 'Preserved draft');
    await tester.pumpAndSettle();
    final reads = repo.reads;
    final header = find
        .descendant(
          of: find.byKey(const ValueKey('storefront-group-details')),
          matching: find.byType(ListTile),
        )
        .first;
    await tester.ensureVisible(header);
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(field, findsNothing);
    expect(repo.saves, isEmpty);
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Preserved draft');
    expect(repo.reads, reads);
    final save = find.byKey(const Key('storefront-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repo.saves, hasLength(1));
    expect(repo.saves.single.patch, containsPair('tagline', 'Preserved draft'));
    expect(repo.saves.single.patch.containsKey('locale_default'), isFalse);
    expect(repo.profile!['locale_default'], 'he');
    expect(repo.saves.single.patch.containsKey('visual_preset'), isFalse);
    expect(repo.profile!['visual_preset'], 'light');
  });
  testWidgets(
    'website colors keep the current theme and save only the edited color',
    (tester) async {
      final repo = _HomeProfileRepo(
        content: {'version': 3, 'visual_preset': 'light'},
      );
      final content = content_fixture.ContentRepo();
      await _pump(
        tester,
        StorefrontSection(
          topic: SettingsTopic.colors,
          seams: _seams(repo, content: content),
        ),
        openGroups: false,
      );
      expect(
        find.byKey(const Key('storefront-visual-preset'), skipOffstage: false),
        findsNothing,
      );
      expect(
        find.byKey(const Key('content-appearance.site_theme-1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('storefront-card-mode')), findsOneWidget);
      expect(find.byKey(const Key('storefront-motion')), findsOneWidget);
      await _tapInSettings(
        tester,
        find.byKey(const Key('storefront-accent-color-advanced')),
      );
      await tester.enterText(
        find.byKey(const Key('storefront-accent-color')),
        '#ffa100',
      );
      await tester.pumpAndSettle();
      await _tapInSettings(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {'accent_color': '#ffa100'});
      expect(repo.profile!['visual_preset'], 'light');
      expect(content.calls, isEmpty);
    },
  );
  testWidgets(
    'failed logo change stays on its tab and leaves the welcome image intact',
    (tester) async {
      final repo =
          _GatedWriteRepo(
              profile: {
                ..._profileJson(version: 3),
                'logo_media_id': _featuredOne,
                'hero_media_id': _featuredTwo,
              },
            )
            ..saveOverrides.add(
              const StorefrontWriteResult(StorefrontWriteStatus.denied),
            );
      final content = content_fixture.ContentRepo();
      await _pump(
        tester,
        StorefrontSection(
          topic: SettingsTopic.welcome,
          seams: StorefrontEditorSeams(
            scopeIdentity: 'logo-save',
            profileRepository: repo,
            mediaRepository: _FakeMediaRepo(),
            branchSource: _FakeBranches(),
            sourceCatalog: _FakeSources(),
            contentRepository: content,
            contentCatalog: content_fixture.ContentCatalog(),
            publisher: StorefrontMediaPublisher(
              invoker: content_fixture.PublisherInvoker(),
              organizationId: _rest,
              restaurantId: _rest,
            ),
          ),
        ),
        openGroups: false,
      );
      final welcome = find.byKey(const Key('content-tab-welcomePageTitle'));
      final logo = find.byKey(const Key('content-tab-websiteLogo'));
      expect(tester.widget<ChoiceChip>(welcome).selected, isTrue);
      await _tapInSettings(tester, logo);
      await _tapInSettings(
        tester,
        find.byKey(const Key('storefront-slot-logo-remove')),
      );
      await tester.tap(
        find.byKey(const Key('storefront-slot-logo-remove-confirm-action')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(repo.saves.single.patch, {'logo_media_id': null});
      expect(tester.widget<ChoiceChip>(welcome).onSelected, isNull);
      repo.gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(logo).selected, isTrue);
      expect(find.text((await _l10n()).storefrontErrorDenied), findsOneWidget);
      await _tapInSettings(tester, welcome);
      expect(tester.widget<ChoiceChip>(welcome).selected, isTrue);
      expect(
        find.byKey(
          const Key('storefront-slot-hero-remove'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(repo.profile!['hero_media_id'], _featuredTwo);
      expect(repo.profile!['logo_media_id'], _featuredOne);
      expect(content.calls, isEmpty);
    },
  );
  for (final role in ['primary', 'accent']) {
    testWidgets(
      '$role visual picker Cancel is clean; Apply waits for Save and reread',
      (tester) async {
        final repo = _FakeProfileRepo(profile: _profileJson(version: 4));
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        final picker = find.byKey(Key('storefront-$role-color-picker'));
        final control = find.byKey(ValueKey('storefront-$role-color-control'));
        final original = tester.widget<StorefrontColorControl>(control).value;
        Future<String> select() async {
          await _tap(tester, picker);
          final square = find.byKey(const Key('storefront-color-sv-field'));
          await tester.ensureVisible(square);
          final rect = tester.getRect(square);
          await tester.tapAt(
            Offset(rect.left + rect.width * .8, rect.top + rect.height * .2),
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
        await _tap(tester, find.byKey(const Key('storefront-color-cancel')));
        expect(tester.widget<StorefrontColorControl>(control).value, original);
        expect(repo.saves, isEmpty);
        expect(_enabled(tester, const Key('storefront-save')), isFalse);
        final selected = await select();
        await _tap(tester, find.byKey(const Key('storefront-color-apply')));
        expect(
          repo.saves,
          isEmpty,
          reason: 'Apply only changes the local draft',
        );
        expect(tester.widget<StorefrontColorControl>(control).value, selected);
        expect(_enabled(tester, const Key('storefront-save')), isTrue);
        await _tap(tester, find.byKey(const Key('storefront-save')));
        expect(repo.saves.single.expectedVersion, 4);
        expect(repo.saves.single.patch, {'${role}_color': selected});
        expect(repo.reads, greaterThanOrEqualTo(2));
        expect(tester.widget<StorefrontColorControl>(control).value, selected);
        expect(_enabled(tester, const Key('storefront-save')), isFalse);
      },
    );
  }
  for (final locale in ['ar', 'he', 'en']) {
    for (final field in ['primary', 'accent']) {
      testWidgets(
        '$locale $field colour retains input state through first dirty transition',
        (tester) async {
          final repo = _FeaturedRepo();
          repo.profile!['is_published'] = true;
          await _pump(
            tester,
            StorefrontSection(
              seams: StorefrontEditorSeams(
                scopeIdentity: 'colour-focus',
                profileRepository: repo,
                mediaRepository: _FakeMediaRepo(),
                branchSource: _FakeBranches(),
                sourceCatalog: _FakeSources(),
                featuredCatalog: _FeaturedCatalog(),
                publisher: StorefrontMediaPublisher(
                  invoker: content_fixture.PublisherInvoker(),
                  organizationId: _rest,
                  restaurantId: _rest,
                ),
              ),
            ),
            locale: locale,
          );
          await _tap(
            tester,
            find.byKey(Key('storefront-$field-color-advanced')),
          );
          final fieldFinder = find.byKey(Key('storefront-$field-color'));
          final editable = find.descendant(
            of: fieldFinder,
            matching: find.byType(EditableText),
          );
          await _tap(tester, fieldFinder);
          final originalState = tester.state<EditableTextState>(editable);
          final focus = originalState.widget.focusNode;
          expect(focus.hasFocus, isTrue);
          // One focus action only. Subsequent text arrives through the active
          // platform text-input connection; tester.enterText would refocus.
          tester.testTextInput.enterText('');
          await tester.pumpAndSettle();
          expect(
            tester.state<EditableTextState>(editable),
            same(originalState),
          );
          expect(originalState.widget.focusNode, same(focus));
          expect(focus.hasFocus, isTrue);
          expect(
            find.byKey(const Key('storefront-featured-separate-edits')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('storefront-media-save-first')),
            findsOneWidget,
          );
          final value = field == 'primary' ? '#211A16' : '#EAB082';
          for (var length = 1; length <= value.length; length++) {
            tester.testTextInput.enterText(value.substring(0, length));
            await tester.pumpAndSettle();
            expect(
              tester.state<EditableTextState>(editable),
              same(originalState),
            );
            expect(focus.hasFocus, isTrue);
          }
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          expect(focus.hasFocus, isFalse);
          expect(originalState.widget.controller.text, value);
          await _tap(tester, find.byKey(const Key('storefront-save')));
          expect(repo.saves, hasLength(1));
          expect(
            repo.saves.single.patch['${field}_color'],
            value.toLowerCase(),
          );
          expect(
            tester.widget<TextField>(fieldFinder).controller!.text,
            value.toLowerCase(),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'old in-flight profile completion cannot refresh or unlock replaced binding',
    (tester) async {
      final first = _GatedWriteRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(first)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Held original intent',
      );
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(find.byKey(const Key('storefront-save')))
          .onPressed!();
      await tester.pump();
      final replacement = _FakeProfileRepo(profile: _profileJson());
      await _pump(
        tester,
        StorefrontSection(seams: _seams(replacement)),
        settle: false,
      );
      first.gate.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(first.saves, hasLength(1));
      expect(replacement.saves, isEmpty);
      expect(
        replacement.reads,
        1,
        reason: 'Late old success cannot launch a new-binding refresh',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .controller!
            .text,
        'Held original intent',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .enabled,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'replaced profile transport retains uncertain legacy request and blocks replay',
    (tester) async {
      final first = _FakeProfileRepo(profile: _profileJson())
        ..saveOverrides.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.uncertain,
            requestId: _retryId,
          ),
        );
      await _pump(tester, StorefrontSection(seams: _seams(first)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Original unresolved draft',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      final original = first.saves.single;
      final retained = tester
          .widget<TextButton>(find.byKey(const Key('storefront-save-retry')))
          .onPressed!;
      final replacement = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(replacement)));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .controller!
            .text,
        'Original unresolved draft',
      );
      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('storefront-save-retry')))
            .onPressed,
        isNull,
      );
      retained();
      await tester.pumpAndSettle();
      expect(first.saves.single, same(original));
      expect(replacement.saves, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  for (final reReadFirst in [false, true]) {
    testWidgets(
      'retained media assignment cannot read or save after disposal; reread=$reReadFirst',
      (tester) async {
        final repo = _FakeProfileRepo(profile: _profileJson());
        final media = _FakeMediaRepo();
        final invoker = content_fixture.PublisherInvoker();
        await _pump(
          tester,
          StorefrontSection(
            seams: StorefrontEditorSeams(
              scopeIdentity: 'disposed-media-scope',
              profileRepository: repo,
              mediaRepository: media,
              branchSource: _FakeBranches(),
              sourceCatalog: _FakeSources(),
              publisher: StorefrontMediaPublisher(
                invoker: invoker,
                organizationId: _rest,
                restaurantId: _rest,
              ),
            ),
          ),
        );
        final assign = tester
            .widget<StorefrontMediaSlot>(
              find.byKey(const ValueKey('storefront-slot-widget-logo')),
            )
            .onAssign;
        final readsBefore = repo.reads, listsBefore = media.lists;
        await tester.pumpWidget(const SizedBox.shrink());
        final result = await assign(
          StorefrontSlot.logo,
          null,
          reReadFirst: reReadFirst,
        );
        expect(result.status, StorefrontWriteStatus.unavailable);
        expect(repo.reads, readsBefore);
        expect(media.lists, listsBefore);
        expect(repo.saves, isEmpty);
        expect(invoker.calls, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
  group('featured product editor', () {
    testWidgets(
      'twelve disables only additional choices; dirty branch prevents selection save',
      (tester) async {
        final ids = List.generate(
          13,
          (n) =>
              '00000000-0000-0000-0000-${(n + 1).toRadixString(16).padLeft(12, '0')}',
        );
        final repo = _FeaturedRepo(ids: ids.take(12).toList());
        final catalog = _FeaturedCatalog(
          options: [
            for (var n = 0; n < ids.length; n++)
              StorefrontFeaturedOption(
                id: ids[n],
                name: 'Product $n',
                categoryName: 'Food',
              ),
          ],
        );
        await _pump(
          tester,
          StorefrontSection(seams: _seams(repo, featuredCatalog: catalog)),
        );
        Finder option(int n) =>
            find.byKey(Key('storefront-featured-item-${ids[n]}'));
        expect(tester.widget<CheckboxListTile>(option(12)).onChanged, isNull);
        expect(tester.widget<CheckboxListTile>(option(0)).onChanged, isNotNull);
        await _tap(tester, option(0));
        expect(
          tester.widget<CheckboxListTile>(option(12)).onChanged,
          isNotNull,
        );
        await _tap(tester, option(12));
        expect(tester.widget<CheckboxListTile>(option(0)).onChanged, isNull);
        expect(
          find.text((await _l10n()).storefrontFeaturedItemsCount(12, 12)),
          findsOneWidget,
        );
        await _tap(
          tester,
          find.byKey(const Key('storefront-featured-discard')),
        );
        await _choose(tester, const Key('storefront-branch'), 'Harbor');
        expect(tester.widget<CheckboxListTile>(option(0)).onChanged, isNull);
        expect(
          _enabled(tester, const Key('storefront-featured-save')),
          isFalse,
        );
        expect(repo.featuredSaves, isEmpty);
        expect(catalog.branches, [
          _branchA,
        ], reason: 'unsaved branch is never a catalog authority');
      },
    );

    testWidgets(
      'late catalog cannot replace a newer saved profile branch/version',
      (tester) async {
        final repo = _FeaturedRepo();
        final catalog = _FeaturedCatalog(options: null);
        final l10n = await _l10n();
        await _pump(
          tester,
          StorefrontSection(seams: _seams(repo, featuredCatalog: catalog)),
        );
        await _choose(tester, const Key('storefront-branch'), 'Harbor');
        final save = tester
            .widget<FilledButton>(find.byKey(const Key('storefront-save')))
            .onPressed!;
        final old = Completer<List<StorefrontFeaturedOption>?>();
        catalog.next = old;
        final reload = tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, l10n.storefrontReloadAction).last,
            )
            .onPressed!;
        reload();
        await tester.pump();
        catalog.options = const [
          StorefrontFeaturedOption(
            id: _featuredTwo,
            name: 'New branch product',
            categoryName: 'Food',
          ),
        ];
        save();
        await tester.pumpAndSettle();
        expect(catalog.branches, [_branchA, _branchA, _branchB]);
        expect(repo.profile!['version'], 2);
        expect(find.text('New branch product'), findsOneWidget);
        old.complete(const [
          StorefrontFeaturedOption(
            id: _featuredOne,
            name: 'Stale old branch product',
            categoryName: 'Food',
          ),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Stale old branch product'), findsNothing);
        expect(find.text('New branch product'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'late catalog and save completions cannot land in another editor identity',
      (tester) async {
        final oldRepo = _FeaturedRepo();
        final oldCatalog = _FeaturedCatalog(options: null);
        final gate = Completer<List<StorefrontFeaturedOption>?>();
        final l10n = await _l10n();
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(
              oldRepo,
              identity: 'old-read',
              featuredCatalog: oldCatalog,
            ),
          ),
        );
        oldCatalog.next = gate;
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, l10n.storefrontReloadAction).last,
            )
            .onPressed!();
        await tester.pump();
        final writing = _FeaturedRepo()
          ..pending = Completer<StorefrontWriteResult>();
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(
              writing,
              identity: 'old-write',
              featuredCatalog: _FeaturedCatalog(),
            ),
          ),
        );
        gate.complete(const [
          StorefrontFeaturedOption(
            id: _featuredOne,
            name: 'Stale scope product',
            categoryName: 'Food',
          ),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Stale scope product'), findsNothing);
        await _tap(
          tester,
          find.byKey(const Key('storefront-featured-item-$_featuredOne')),
        );
        tester
            .widget<FilledButton>(
              find.byKey(const Key('storefront-featured-save')),
            )
            .onPressed!();
        await tester.pump();
        final current = _FeaturedRepo(ids: [_featuredTwo]);
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(
              current,
              identity: 'current',
              featuredCatalog: _FeaturedCatalog(),
            ),
          ),
        );
        final reads = current.reads;
        writing.pending!.complete(
          const StorefrontWriteResult(StorefrontWriteStatus.ok, version: 2),
        );
        await tester.pumpAndSettle();
        expect(
          current.reads,
          reads,
          reason: 'old completion cannot refresh current scope',
        );
        expect(current.featuredSaves, isEmpty);
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const Key('storefront-featured-item-$_featuredTwo')),
              )
              .value,
          isTrue,
        );
        expect(find.text(l10n.storefrontFeaturedItemsSaved), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    for (final locale in ['ar', 'he', 'en']) {
      testWidgets(
        '$locale real control saves scoped choices at390px and large text',
        (tester) async {
          final repo = _FeaturedRepo(branch: _branchB);
          final catalog = _FeaturedCatalog();
          await _pump(
            tester,
            StorefrontSection(seams: _seams(repo, featuredCatalog: catalog)),
            locale: locale,
          );
          tester.view.physicalSize = const Size(390, 900);
          tester.platformDispatcher.textScaleFactorTestValue = 1.6;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpAndSettle();
          expect(
            catalog.branches,
            [_branchB],
            reason: 'saved storefront branch, not membership scope',
          );
          final l10n = await _l10n(locale);
          expect(find.text(l10n.storefrontFeaturedItemsTitle), findsOneWidget);
          await _tap(
            tester,
            find.byKey(const Key('storefront-featured-item-$_featuredOne')),
          );
          await _tap(tester, find.byKey(const Key('storefront-featured-save')));
          expect(repo.featuredSaves.single.patch, {
            'featured_item_ids': [_featuredOne],
          });
          expect(repo.profile!['featured_item_ids'], [_featuredOne]);
          expect(repo.blockedMutations, 1);
          expect(repo.saves, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      'old backend capability cannot load or pretend to save selections',
      (tester) async {
        final repo = _FakeProfileRepo(profile: _profileJson());
        final catalog = _FeaturedCatalog();
        await _pump(
          tester,
          StorefrontSection(seams: _seams(repo, featuredCatalog: catalog)),
        );
        expect(
          find.byKey(const Key('storefront-featured-unsupported')),
          findsOneWidget,
        );
        expect(catalog.branches, isEmpty);
        expect(find.byKey(const Key('storefront-featured-save')), findsNothing);
      },
    );
    testWidgets(
      'duplicate callback sends once; unknown retry retains deep-frozen body/id/version',
      (tester) async {
        final repo = _FeaturedRepo()
          ..pending = Completer<StorefrontWriteResult>();
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(repo, featuredCatalog: _FeaturedCatalog()),
          ),
        );
        await _tap(
          tester,
          find.byKey(const Key('storefront-featured-item-$_featuredOne')),
        );
        final callback = tester
            .widget<FilledButton>(
              find.byKey(const Key('storefront-featured-save')),
            )
            .onPressed!;
        callback();
        await tester.pump();
        callback();
        await tester.pump();
        expect(repo.featuredSaves, hasLength(1));
        expect(repo.blockedMutations, 1);
        final first = repo.featuredSaves.single;
        expect(first.patch, {
          'featured_item_ids': [_featuredOne],
        });
        repo.pending!.complete(
          const StorefrontWriteResult(StorefrontWriteStatus.uncertain),
        );
        await tester.pumpAndSettle();
        expect(
          repo.featuredSaves,
          hasLength(1),
          reason: 'no automatic POST retry',
        );
        repo.pending = null;
        repo.results.add(
          const StorefrontWriteResult(StorefrontWriteStatus.denied),
        );
        await _tap(tester, find.byKey(const Key('storefront-featured-retry')));
        expect(repo.featuredSaves, hasLength(2));
        expect(repo.featuredSaves.last.patch, first.patch);
        expect(repo.featuredSaves.last.requestId, first.requestId);
        expect(repo.featuredSaves.last.expectedVersion, first.expectedVersion);
        expect(
          find.byKey(const Key('storefront-featured-retry')),
          findsOneWidget,
        );
        expect(
          _enabled(tester, const Key('storefront-featured-save')),
          isFalse,
        );
      },
    );
    testWidgets(
      'stale saved IDs require deliberate removal and never invent product labels',
      (tester) async {
        const stale = '00000000-0000-0000-0000-00000000f099';
        final repo = _FeaturedRepo(ids: [stale]);
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(repo, featuredCatalog: _FeaturedCatalog()),
          ),
        );
        expect(
          find.byKey(const Key('storefront-featured-stale-selection')),
          findsOneWidget,
        );
        expect(find.text(stale), findsNothing);
        expect(
          _enabled(tester, const Key('storefront-featured-save')),
          isFalse,
        );
        await _tap(
          tester,
          find.byKey(const Key('storefront-featured-remove-unavailable')),
        );
        await _tap(tester, find.byKey(const Key('storefront-featured-save')));
        expect(repo.profile!['featured_item_ids'], isEmpty);
      },
    );
    testWidgets('retained callback cannot save after editor scope disposal', (
      tester,
    ) async {
      final old = _FeaturedRepo();
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(
            old,
            identity: 'old',
            featuredCatalog: _FeaturedCatalog(),
          ),
        ),
      );
      await _tap(
        tester,
        find.byKey(const Key('storefront-featured-item-$_featuredOne')),
      );
      final callback = tester
          .widget<FilledButton>(
            find.byKey(const Key('storefront-featured-save')),
          )
          .onPressed!;
      final current = _FeaturedRepo();
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(
            current,
            identity: 'current',
            featuredCatalog: _FeaturedCatalog(),
          ),
        ),
      );
      callback();
      await tester.pumpAndSettle();
      expect(old.featuredSaves, isEmpty);
      expect(current.featuredSaves, isEmpty);
    });
    testWidgets(
      'unavailable catalog is not an empty successful menu or selectable data',
      (tester) async {
        final repo = _FeaturedRepo();
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(
              repo,
              featuredCatalog: _FeaturedCatalog(options: null),
            ),
          ),
        );
        expect(
          find.byKey(const Key('storefront-featured-catalog-unavailable')),
          findsOneWidget,
        );
        expect(
          _enabled(tester, const Key('storefront-featured-save')),
          isFalse,
        );
        expect(repo.featuredSaves, isEmpty);
      },
    );
  });
  group('Home content editor', () {
    for (final status in [
      StorefrontContentReadStatus.ok,
      StorefrontContentReadStatus.denied,
    ]) {
      testWidgets('welcome uses only the content editor on a $status read', (
        tester,
      ) async {
        final repo = _HomeProfileRepo(content: {'version': 3});
        final content = content_fixture.ContentRepo()..readStatus = status;
        await _pump(
          tester,
          StorefrontSection(
            topic: SettingsTopic.welcome,
            seams: _seams(repo, content: content),
          ),
          openGroups: false,
        );
        expect(
          find.byKey(const Key('storefront-content-editor')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const Key('storefront-home-headline'),
            skipOffstage: false,
          ),
          findsNothing,
        );
        expect(
          find.byKey(const Key('storefront-home-save'), skipOffstage: false),
          findsNothing,
        );
        expect(
          find.byKey(const Key('content-hero-headline')),
          status == StorefrontContentReadStatus.ok
              ? findsOneWidget
              : findsNothing,
        );
        expect(repo.homeSaves, isEmpty);
      });
    }
    for (final topic in [SettingsTopic.welcome, SettingsTopic.content]) {
      testWidgets(
        '$topic keeps a single plain editor when no content repository exists',
        (tester) async {
          final repo = _HomeProfileRepo();
          await _pump(
            tester,
            StorefrontSection(topic: topic, seams: _seams(repo)),
            openGroups: false,
          );
          expect(
            find.byKey(const Key('storefront-content-editor')),
            findsNothing,
          );
          final headline = find.byKey(const Key('storefront-home-headline'));
          expect(headline, findsOneWidget);
          await tester.enterText(headline, 'Welcome');
          await tester.pumpAndSettle();
          await _tapInSettings(
            tester,
            find.byKey(const Key('storefront-home-save')),
          );
          expect(repo.homeSaves.single.patch['hero_headline'], 'Welcome');
        },
      );
    }
    testWidgets('disposed scope cannot start a save from a retained callback', (
      tester,
    ) async {
      final first = _HomeProfileRepo();
      await _pump(tester, StorefrontSection(seams: _seams(first)));
      await tester.enterText(
        find.byKey(const Key('storefront-home-headline')),
        'Old scope draft',
      );
      await tester.pump();
      final callback = tester
          .widget<FilledButton>(find.byKey(const Key('storefront-home-save')))
          .onPressed!;
      final second = _HomeProfileRepo();
      await _pump(
        tester,
        StorefrontSection(seams: _seams(second, identity: 'scope-B')),
      );
      callback();
      await tester.pumpAndSettle();
      expect(first.homeSaves, isEmpty);
      expect(second.homeSaves, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('missing profile uses normal creation rather than Home save', (
      tester,
    ) async {
      final repo = _HomeProfileRepo()..profile = null;
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.byKey(const Key('storefront-slug')), findsOneWidget);
      expect(find.byKey(const Key('storefront-home-save')), findsNothing);
      expect(repo.homeSaves, isEmpty);
    });

    testWidgets(
      'duplicate callback during an in-flight save never sends twice',
      (tester) async {
        final repo = _HomeProfileRepo()
          ..pending = Completer<StorefrontWriteResult>();
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'One save',
        );
        await tester.pump();
        final callback = tester
            .widget<FilledButton>(find.byKey(const Key('storefront-home-save')))
            .onPressed!;
        callback();
        await tester.pump();
        callback();
        await tester.pump();
        expect(repo.homeSaves, hasLength(1));
        expect(_enabled(tester, const Key('storefront-home-save')), isFalse);
        repo.pending!.complete(
          const StorefrontWriteResult(StorefrontWriteStatus.unavailable),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'authorization loss on replay retains the original uncertainty',
      (tester) async {
        final repo = _HomeProfileRepo()
          ..homeResults.addAll(const [
            StorefrontWriteResult(StorefrontWriteStatus.uncertain),
            StorefrontWriteResult(StorefrontWriteStatus.denied),
          ]);
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'Preserve me',
        );
        await _tap(tester, find.byKey(const Key('storefront-home-save')));
        await _tap(tester, find.byKey(const Key('storefront-home-retry')));
        expect(repo.homeSaves, hasLength(2));
        expect(repo.homeSaves[1].requestId, repo.homeSaves[0].requestId);
        expect(find.byKey(const Key('storefront-home-retry')), findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('storefront-home-headline')),
              )
              .enabled,
          isFalse,
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('storefront-home-headline')),
              )
              .controller!
              .text,
          'Preserve me',
        );
      },
    );

    testWidgets('profile removal refreshes the normal create workflow', (
      tester,
    ) async {
      final repo = _HomeProfileRepo()
        ..homeResults.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.invalid,
            reason: 'not_found',
          ),
        );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-home-headline')),
        'Before removal',
      );
      repo.profile = null;
      await _tap(tester, find.byKey(const Key('storefront-home-save')));
      expect(find.byKey(const Key('storefront-slug')), findsOneWidget);
      expect(find.byKey(const Key('storefront-home-save')), findsNothing);
      final l10n = await _l10n();
      expect(
        find.text(l10n.storefrontHomeContentProfileMissing),
        findsOneWidget,
      );
      expect(repo.homeSaves, hasLength(1));
    });

    testWidgets('older backend remains honestly unavailable', (tester) async {
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(
        find.byKey(const Key('storefront-home-unsupported')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('storefront-home-save')), findsNothing);
      expect(find.byKey(const Key('storefront-display-name')), findsOneWidget);
    });

    for (final locale in ['ar', 'he', 'en']) {
      testWidgets('$locale labels and empty preview use only real fallback', (
        tester,
      ) async {
        final repo = _HomeProfileRepo();
        final l10n = await _l10n(locale);
        await _pump(
          tester,
          StorefrontSection(seams: _seams(repo)),
          locale: locale,
        );
        tester.view.physicalSize = const Size(390, 2000);
        await tester.pumpAndSettle();
        expect(find.text(l10n.storefrontHomeContentTitle), findsOneWidget);
        expect(find.text(l10n.storefrontHeroHeadlineLabel), findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('storefront-home-preview-headline')),
              )
              .data,
          'Cafe Roma',
        );
        expect(
          find.byKey(const Key('storefront-home-preview-subline')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('storefront-home-preview-announcement')),
          findsNothing,
        );
        expect(_enabled(tester, const Key('storefront-home-save')), isFalse);
        expect(
          Directionality.of(
            tester.element(
              find.byKey(const Key('storefront-home-preview-headline')),
            ),
          ),
          locale == 'en' ? TextDirection.ltr : TextDirection.rtl,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'dedicated save sends all three fields with shared version and refreshes',
      (tester) async {
        final repo = _HomeProfileRepo();
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          '  <b>اسم المطعم</b>  ',
        );
        await tester.enterText(
          find.byKey(const Key('storefront-home-announcement')),
          'إعلان حقيقي',
        );
        await _tap(tester, find.byKey(const Key('storefront-home-save')));
        expect(repo.homeSaves, hasLength(1));
        expect(repo.saves, isEmpty);
        expect(repo.homeSaves.single.expectedVersion, 1);
        expect(repo.homeSaves.single.requestId, isNotNull);
        expect(repo.homeSaves.single.patch, {
          'hero_headline': '  <b>اسم المطعم</b>  ',
          'hero_subline': '',
          'announcement_text': 'إعلان حقيقي',
        });
        expect(repo.profile!['version'], 2);
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('storefront-home-preview-headline')),
              )
              .data,
          '<b>اسم المطعم</b>',
        );
        expect(_enabled(tester, const Key('storefront-home-save')), isFalse);
        final l10n = await _l10n();
        expect(find.text(l10n.storefrontHomeContentSaved), findsOneWidget);
      },
    );

    testWidgets(
      'control/bounds reject and separate unsaved edits cannot be lost',
      (tester) async {
        final repo = _HomeProfileRepo();
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'x' * 121,
        );
        await tester.pump();
        expect(_enabled(tester, const Key('storefront-home-save')), isFalse);
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'New headline',
        );
        await tester.enterText(
          find.byKey(const Key('storefront-display-name')),
          'Other profile draft',
        );
        await tester.pump();
        expect(_enabled(tester, const Key('storefront-home-save')), isFalse);
        expect(_enabled(tester, const Key('storefront-save')), isFalse);
        expect(
          find.byKey(const Key('storefront-home-separate-edits')),
          findsOneWidget,
        );
        await _tap(tester, find.byKey(const Key('storefront-home-discard')));
        expect(_enabled(tester, const Key('storefront-save')), isTrue);
        expect(repo.homeSaves, isEmpty);
      },
    );

    testWidgets(
      'unknown write locks draft and explicit retry keeps original identity',
      (tester) async {
        final repo = _HomeProfileRepo()
          ..homeResults.add(
            const StorefrontWriteResult(StorefrontWriteStatus.uncertain),
          );
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'Keep exact draft',
        );
        await _tap(tester, find.byKey(const Key('storefront-home-save')));
        expect(repo.homeSaves, hasLength(1));
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('storefront-home-headline')),
              )
              .enabled,
          isFalse,
        );
        await tester.pump(const Duration(seconds: 5));
        expect(repo.homeSaves, hasLength(1));
        await _tap(tester, find.byKey(const Key('storefront-home-retry')));
        expect(repo.homeSaves, hasLength(2));
        expect(repo.homeSaves[1].requestId, repo.homeSaves[0].requestId);
        expect(
          repo.homeSaves[1].expectedVersion,
          repo.homeSaves[0].expectedVersion,
        );
        expect(repo.homeSaves[1].patch, repo.homeSaves[0].patch);
        expect(repo.profile!['hero_headline'], 'Keep exact draft');
      },
    );

    testWidgets(
      'known conflict refreshes; failed refresh locks stale profile',
      (tester) async {
        final repo = _HomeProfileRepo()
          ..homeResults.add(
            const StorefrontWriteResult(
              StorefrontWriteStatus.conflict,
              version: 2,
            ),
          );
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'Losing edit',
        );
        repo.profile!['hero_headline'] = 'Other manager';
        repo.profile!['version'] = 2;
        await _tap(tester, find.byKey(const Key('storefront-home-save')));
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('storefront-home-headline')),
              )
              .controller!
              .text,
          'Other manager',
        );
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'Another edit',
        );
        repo.readOverrides.add(const StorefrontProfileRead.unavailable());
        await _tap(tester, find.byKey(const Key('storefront-home-save')));
        expect(find.byKey(const Key('storefront-stale')), findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('storefront-home-headline')),
              )
              .enabled,
          isFalse,
        );
      },
    );

    testWidgets(
      'scope change drops previous draft and pending response without retry',
      (tester) async {
        final first = _HomeProfileRepo()
          ..pending = Completer<StorefrontWriteResult>();
        await _pump(tester, StorefrontSection(seams: _seams(first)));
        await tester.enterText(
          find.byKey(const Key('storefront-home-headline')),
          'Tenant A',
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('storefront-home-save')),
        );
        await tester.tap(find.byKey(const Key('storefront-home-save')));
        await tester.pump();
        final second = _HomeProfileRepo(content: {'hero_headline': 'Tenant B'});
        await _pump(
          tester,
          StorefrontSection(seams: _seams(second, identity: 'restaurant-B')),
        );
        first.pending!.complete(
          const StorefrontWriteResult(StorefrontWriteStatus.ok),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(
                find.byKey(const Key('storefront-home-headline')),
              )
              .controller!
              .text,
          'Tenant B',
        );
        expect(first.homeSaves, hasLength(1));
        expect(second.homeSaves, isEmpty);
      },
    );
  });

  group('read before edit', () {
    testWidgets('unwired: an honest note, no fields', (tester) async {
      final l10n = await _l10n();
      await _pump(tester, const StorefrontSection(seams: null));
      expect(find.text(l10n.storefrontUnavailableNote), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await _pump(tester, const StorefrontSection(seams: null, isDemo: true));
      expect(find.text(l10n.storefrontDemoNote), findsOneWidget);
    });

    testWidgets('denied: the honest note and NO fields', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..readOverrides.add(const StorefrontProfileRead.denied());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.byKey(const Key('storefront-denied')), findsOneWidget);
      expect(find.text(l10n.storefrontDeniedNote), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byKey(const Key('storefront-save')), findsNothing);
      expect(find.byKey(const Key('storefront-publish')), findsNothing);
      expect(repo.saves, isEmpty);
    });

    testWidgets('unavailable / malformed: retry, then the editor', (
      tester,
    ) async {
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..readOverrides.addAll(const [
          StorefrontProfileRead.unavailable(code: '42501'),
          StorefrontProfileRead.malformed(
            StorefrontDecodeException('profile.slug'),
          ),
        ]);
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.byKey(const Key('storefront-load-failed')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await _tap(tester, find.byKey(const Key('storefront-retry')));
      expect(find.byKey(const Key('storefront-load-failed')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('storefront-retry')));
      expect(find.byKey(const Key('storefront-slug-readonly')), findsOneWidget);
      expect(repo.reads, 3);
    });
  });

  group('create', () {
    testWidgets('requires branch + slug; the first save confirms permanence', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo();
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repo), defaultDisplayName: 'Cafe Roma'),
      );
      expect(find.text(l10n.storefrontCreateIntro), findsOneWidget);
      expect(
        find.byKey(const Key('storefront-media-needs-profile')),
        findsOneWidget,
      );
      const save = Key('storefront-save');
      expect(_enabled(tester, save), isFalse);

      await tester.enterText(
        find.byKey(const Key('storefront-slug')),
        'cafe-roma',
      );
      await tester.pumpAndSettle();
      expect(_enabled(tester, save), isFalse, reason: 'no branch yet');

      await _choose(tester, const Key('storefront-branch'), 'Harbor');
      expect(_enabled(tester, save), isTrue);

      // Client-side grammar: shape, reserved words.
      for (final bad in ['Cafe Roma', 'ab', 'api', 'cafe--roma']) {
        await tester.enterText(find.byKey(const Key('storefront-slug')), bad);
        await tester.pumpAndSettle();
        expect(_enabled(tester, save), isFalse, reason: bad);
        expect(find.text(l10n.storefrontSlugInvalid), findsOneWidget);
      }
      await tester.enterText(
        find.byKey(const Key('storefront-slug')),
        'cafe-roma',
      );
      await tester.pumpAndSettle();

      // Cancel the permanence dialog: nothing is sent.
      await _tap(tester, find.byKey(save));
      expect(
        find.byKey(const Key('storefront-create-confirm')),
        findsOneWidget,
      );
      expect(find.text(l10n.storefrontCreateConfirmBody), findsOneWidget);
      expect(find.text('/s/cafe-roma'), findsOneWidget);
      await tester.tap(find.text(l10n.adminCancel));
      await tester.pumpAndSettle();
      expect(repo.saves, isEmpty);

      await _tap(tester, find.byKey(save));
      await tester.tap(
        find.byKey(const Key('storefront-create-confirm-action')),
      );
      await tester.pumpAndSettle();
      expect(repo.saves, hasLength(1));
      expect(repo.saves.single.expectedVersion, 0);
      expect(repo.saves.single.patch, {
        'slug': 'cafe-roma',
        'storefront_branch_id': _branchB,
        'display_name': 'Cafe Roma',
      });
      // Re-read after the save: the slug is now read-only text.
      expect(find.byKey(const Key('storefront-slug')), findsNothing);
      expect(find.byKey(const Key('storefront-slug-readonly')), findsOneWidget);
      expect(find.text(l10n.storefrontSaved), findsOneWidget);
    });
  });

  group('create (unknown outcome)', () {
    testWidgets('an uncertain create offers Try again with the SAME request', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo()
        ..saveOverrides.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.uncertain,
            requestId: _retryId,
          ),
        );
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repo), defaultDisplayName: 'Cafe Roma'),
      );
      await tester.enterText(
        find.byKey(const Key('storefront-slug')),
        'cafe-roma',
      );
      await tester.pumpAndSettle();
      await _choose(tester, const Key('storefront-branch'), 'Downtown');
      await _tap(tester, find.byKey(const Key('storefront-save')));
      await tester.tap(
        find.byKey(const Key('storefront-create-confirm-action')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.storefrontErrorUncertain), findsOneWidget);
      await _tap(tester, find.byKey(const Key('storefront-save-retry')));
      expect(repo.saves, hasLength(2));
      expect(repo.saves[1].requestId, _retryId);
      expect(repo.saves[1].expectedVersion, 0);
      expect(repo.saves[1].patch, repo.saves[0].patch);
      expect(find.byKey(const Key('storefront-slug-readonly')), findsOneWidget);
    });
  });

  group('after creation', () {
    testWidgets(
      'the saved slug has a full localized link and unpublished copying is disabled',
      (tester) async {
        final l10n = await _l10n();
        final repo = _FakeProfileRepo(profile: _profileJson());
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        final slug = tester.widget<Text>(
          find.byKey(const Key('storefront-slug-readonly')),
        );
        expect(slug.data, 'cafe-roma');
        expect(find.text(l10n.storefrontSlugPermanentNote), findsOneWidget);
        final path = find.byKey(const Key('storefront-path'));
        expect(
          tester.widget<Text>(path).data,
          'https://menu.bizbot.systems/ar/s/cafe-roma',
        );
        expect(tester.widget<Text>(path).textDirection, TextDirection.ltr);
        expect(find.text(l10n.storefrontPathNote), findsNothing);
        expect(
          tester
              .widget<TextButton>(find.byKey(const Key('storefront-copy-link')))
              .onPressed,
          isNull,
        );
        expect(find.byKey(const Key('storefront-slug')), findsNothing);
      },
    );

    testWidgets('copy uses the published menu and selected link language', (
      tester,
    ) async {
      final repo = _FakeProfileRepo(profile: _profileJson(published: true));
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await _choose(
        tester,
        const Key('storefront-link-language'),
        'Link language · Hebrew',
      );
      final path = tester.widget<Text>(
        find.byKey(const Key('storefront-path')),
      );
      expect(path.data, 'https://menu.bizbot.systems/he/s/cafe-roma');
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await _tap(tester, find.byKey(const Key('storefront-copy-link')));
      expect(copied, path.data);
      expect(repo.saves, isEmpty);
    });

    testWidgets(
      'stored-only locale is hidden; pickup and pause help stay truthful',
      (tester) async {
        final l10n = await _l10n();
        await _pump(
          tester,
          StorefrontSection(
            seams: _seams(_FakeProfileRepo(profile: _profileJson())),
          ),
        );
        expect(find.byKey(const Key('storefront-locale')), findsNothing);
        expect(find.text(l10n.storefrontLocaleHelp), findsNothing);
        expect(find.text(l10n.storefrontPickupHelp), findsOneWidget);
        expect(find.text(l10n.storefrontPauseHelp), findsOneWidget);
        expect(find.byKey(const Key('storefront-pause-zone')), findsOneWidget);
        expect(find.text(l10n.storefrontBlockersSavedNote), findsOneWidget);
      },
    );

    testWidgets('no ordering / delivery control anywhere', (tester) async {
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(_FakeProfileRepo(profile: _profileJson())),
        ),
      );
      final keyed = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> &&
            (k.value.contains('ordering') || k.value.contains('delivery'));
      });
      expect(keyed, findsNothing);
      // The only service switch is pickup. Each weekday has its own switch.
      final weekly = find.descendant(
        of: find.byType(OpeningHoursEditor),
        matching: find.byType(Switch),
      );
      expect(weekly, findsNWidgets(7));
      expect(find.byType(Switch), findsNWidgets(8));
      expect(find.byKey(const Key('storefront-pickup')), findsOneWidget);
    });

    testWidgets('Save sends ONLY the changed keys with the current version', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson(version: 4));
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(_enabled(tester, const Key('storefront-save')), isFalse);

      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        '  Fresh pasta  ',
      );
      await _choose(
        tester,
        const Key('storefront-motion'),
        l10n.storefrontMotionLively,
      );
      await _enterColor(tester, 'primary', '#1A2B3C');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);

      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.expectedVersion, 4);
      expect(repo.saves.single.patch, {
        'tagline': 'Fresh pasta',
        'primary_color': '#1a2b3c',
        'motion': 'lively',
      });
      expect(find.text(l10n.storefrontSaved), findsOneWidget);
      // Re-read: the saved values are the new baseline (nothing dirty).
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      expect(repo.reads, greaterThanOrEqualTo(2));
    });

    testWidgets('DASH-6: a display-name-only save sends exactly that key — '
        'never the (immutable) slug', (tester) async {
      final repo = _FakeProfileRepo(profile: _profileJson(version: 3));
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-display-name')),
        '  Roma Two  ',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      final save = repo.saves.single;
      expect(save.expectedVersion, 3);
      expect(save.patch, {'display_name': 'Roma Two'});
      expect(save.patch.containsKey('slug'), isFalse);
      expect(repo.profile!['slug'], 'cafe-roma');
    });

    testWidgets('a blank optional field is sent as null', (tester) async {
      final repo = _FakeProfileRepo(
        profile: {..._profileJson(), 'public_city': 'Haifa'},
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(find.byKey(const Key('storefront-city')), '   ');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {'public_city': null});
    });

    testWidgets('client-side mirrors block Save (phone, colour, length)', (
      tester,
    ) async {
      final l10n = await _l10n();
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(_FakeProfileRepo(profile: _profileJson())),
        ),
      );
      const save = Key('storefront-save');
      await tester.enterText(find.byKey(const Key('storefront-phone')), '12');
      await tester.pumpAndSettle();
      expect(find.text(l10n.storefrontPhoneInvalid), findsOneWidget);
      expect(_enabled(tester, save), isFalse);
      for (final ok in ['+972501234567', '050-123-4567', '03 123 4567']) {
        await tester.enterText(find.byKey(const Key('storefront-phone')), ok);
        await tester.pumpAndSettle();
        expect(_enabled(tester, save), isTrue, reason: ok);
      }
      await _enterColor(tester, 'accent', 'orange');
      await tester.pumpAndSettle();
      expect(find.text(l10n.storefrontColorInvalid), findsOneWidget);
      expect(_enabled(tester, save), isFalse);
      await _enterColor(tester, 'accent', '#e07b2c');
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'x' * 91,
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.storefrontTooLong(90)), findsOneWidget);
      expect(_enabled(tester, save), isFalse);
    });

    testWidgets('the primary colour shows the truthful contrast warning', (
      tester,
    ) async {
      final l10n = await _l10n();
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(_FakeProfileRepo(profile: _profileJson())),
        ),
      );
      const warning = Key('storefront-primary-contrast-warning');
      expect(find.byKey(warning), findsNothing, reason: '#13322a supported');
      for (final hex in ['#e07b2c', '#ffffff']) {
        await _enterColor(tester, 'primary', hex);
        await tester.pumpAndSettle();
        expect(find.byKey(warning), findsOneWidget, reason: hex);
        expect(
          find.text(storefrontContentCopy(l10n, 'colorContrastHelp')),
          findsOneWidget,
        );
      }
    });

    testWidgets('pause: set (RFC 3339 with offset on the wire) and clear', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      // Always in the future (a past pause end is refused when picked).
      final local = DateTime(DateTime.now().year + 1, 10, 1, 18, 0);
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(repo),
          pickPauseUntil: (context, initial) async => local,
        ),
      );
      await _tap(tester, find.byKey(const Key('storefront-pause-set')));
      expect(find.text('${local.year}-10-01 18:00'), findsOneWidget);
      expect(find.text(l10n.storefrontPausedUntilLabel), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('storefront-pause-reason')),
        'Staff training',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      final patch = repo.saves.single.patch;
      final wire = patch['paused_until']! as String;
      expect(isStorefrontInstantText(wire), isTrue, reason: wire);
      expect(wire, isNot(endsWith('Z')));
      expect(DateTime.parse(wire).isAtSameMomentAs(local), isTrue);
      expect(patch['pause_reason'], 'Staff training');

      await _tap(tester, find.byKey(const Key('storefront-pause-clear')));
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.last.patch, {'paused_until': null});
    });

    testWidgets('a pause end at or before now is refused when picked', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(repo),
          pickPauseUntil: (context, initial) async =>
              DateTime.now().subtract(const Duration(hours: 4)),
        ),
      );
      await _tap(tester, find.byKey(const Key('storefront-pause-set')));
      expect(find.byKey(const Key('storefront-pause-past')), findsOneWidget);
      expect(find.text(l10n.storefrontPausePast), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('storefront-paused-until-value')),
            )
            .data,
        l10n.storefrontNotPaused,
      );
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
      expect(repo.saves, isEmpty);
    });

    testWidgets('a saved pause end in the past reads "Pause ended at", never '
        '"Paused until"', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: {..._profileJson(), 'paused_until': '2020-01-01T10:00:00Z'},
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('storefront-paused-until-label')),
            )
            .data,
        l10n.storefrontPauseEndedLabel,
      );
      expect(find.text(l10n.storefrontPausedUntilLabel), findsNothing);
      // It is the SAVED value, not an edit: no error, nothing to save.
      expect(find.byKey(const Key('storefront-pause-past')), findsNothing);
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      // It can still be cleared.
      await _tap(tester, find.byKey(const Key('storefront-pause-clear')));
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {'paused_until': null});
    });

    testWidgets('an unsaved pause end that passes before Save is refused at '
        'Save', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(repo),
          pickPauseUntil: (context, initial) async =>
              DateTime.now().add(const Duration(milliseconds: 300)),
        ),
      );
      await _tap(tester, find.byKey(const Key('storefront-pause-set')));
      expect(find.text(l10n.storefrontPausedUntilLabel), findsOneWidget);
      expect(_enabled(tester, const Key('storefront-save')), isTrue);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      // The button was built before the time passed: the press re-checks.
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves, isEmpty);
      expect(find.byKey(const Key('storefront-pause-past')), findsOneWidget);
      expect(find.text(l10n.storefrontPauseEndedLabel), findsOneWidget);
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
    });

    testWidgets('opening hours edits are sent in the validator grammar', (
      tester,
    ) async {
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await _tap(tester, find.byKey(const Key('storefront-hours-add-0')));
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {
        'opening_hours': {
          'weekly': [
            {'dow': 0, 'open': '09:00', 'close': '17:00'},
          ],
          'exceptions': <Object?>[],
        },
      });
    });

    testWidgets('invalid hours block Save until fixed', (tester) async {
      final l10n = await _l10n();
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(_FakeProfileRepo(profile: _profileJson())),
          pickTime: (context, initial) async => '09:00',
        ),
      );
      await _tap(tester, find.byKey(const Key('storefront-hours-add-3')));
      await _tap(tester, find.byKey(const Key('storefront-hours-close-3-0')));
      expect(find.text(l10n.storefrontHoursInvalid), findsOneWidget);
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
    });
  });

  group('hours edge cases', () {
    testWidgets('a draft branch without its own zone shows the RESTAURANT '
        'zone (the server rule), never the saved branch\'s zone', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: _profileJson(),
        timezone: 'Europe/London',
      );
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repo, branches: _ZonedBranches())),
      );
      expect(
        find.text(l10n.storefrontHoursTimezone('Europe/London')),
        findsOneWidget,
      );
      await _choose(tester, const Key('storefront-branch'), 'Harbor');
      expect(
        find.text(l10n.storefrontHoursTimezone('Asia/Jerusalem')),
        findsOneWidget,
      );
      expect(
        find.text(l10n.storefrontHoursTimezone('Europe/London')),
        findsNothing,
      );
    });

    testWidgets('stored hours with incomplete entries (accepted by the '
        'database check) load flagged, and can be replaced', (tester) async {
      final repo = _FakeProfileRepo(
        profile: _profileJson(
          openingHours: {
            'weekly': [
              {'dow': 1, 'open': '09:00'},
              {'dow': 2, 'open': '10:00', 'close': '14:00'},
            ],
          },
        ),
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      // The card loads (it used to fail the whole read, for good).
      expect(find.byKey(const Key('storefront-load-failed')), findsNothing);
      expect(
        find.byKey(const Key('storefront-hours-unreadable')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      await _tap(tester, find.byKey(const Key('storefront-hours-repair')));
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {
        'opening_hours': {
          'weekly': [
            {'dow': 2, 'open': '10:00', 'close': '14:00'},
          ],
          'exceptions': <Object?>[],
        },
      });
      // The clean re-read clears the note.
      expect(
        find.byKey(const Key('storefront-hours-unreadable')),
        findsNothing,
      );
    });

    testWidgets('C10 / OQ-1: unreadable AUTHORITATIVE hours ({"weekly":[{}]}) '
        'show an explicit error and disable Publish; the stored value is '
        'never replaced by empty/default hours until an explicit repair is '
        'saved', (tester) async {
      final l10n = await _l10n();
      const unreadable = {
        'weekly': [<String, Object?>{}],
      };
      final repo = _FakeProfileRepo(
        profile: _profileJson(openingHours: unreadable),
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      // An explicit ERROR (error colour), not a soft note.
      final error = find.byKey(const Key('storefront-hours-unreadable'));
      expect(error, findsOneWidget);
      expect(tester.widget<Text>(error).data, l10n.storefrontHoursUnreadable);
      expect(
        tester.widget<Text>(error).style?.color,
        Theme.of(tester.element(error)).colorScheme.error,
      );
      // The server's blockers are empty (the database check accepts the
      // value), but Publish is disabled and nothing claims "ready".
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);
      expect(find.byKey(const Key('storefront-ready')), findsNothing);
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('storefront-blocker-hours_unreadable')),
            )
            .data,
        l10n.storefrontBlockerHoursUnreadable,
      );
      // No hours edit can silently replace it: the editor is locked.
      for (final k in ['storefront-hours-add-1', 'storefront-hours-add-6']) {
        expect(
          tester.widget<TextButton>(find.byKey(Key(k))).onPressed,
          isNull,
          reason: k,
        );
      }
      // Another field's save leaves the stored hours exactly as they are.
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {'tagline': 'Fresh'});
      expect(repo.profile!['opening_hours'], unreadable);
      expect(error, findsOneWidget);
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);

      // The explicit repair: the editor unlocks, the draft is dirty.
      await _tap(tester, find.byKey(const Key('storefront-hours-repair')));
      expect(
        find.byKey(const Key('storefront-hours-repair-pending')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('storefront-hours-add-1')))
            .onPressed,
        isNotNull,
      );
      await _tap(tester, find.byKey(const Key('storefront-hours-add-1')));
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.last.patch, {
        'opening_hours': {
          'weekly': [
            {'dow': 1, 'open': '09:00', 'close': '17:00'},
          ],
          'exceptions': <Object?>[],
        },
      });
      expect(error, findsNothing);
      expect(find.byKey(const Key('storefront-ready')), findsOneWidget);
      expect(_enabled(tester, const Key('storefront-publish')), isTrue);
    });

    testWidgets('cinematic hours fixture permits a colour-only profile Save', (
      tester,
    ) async {
      // Read the exact JSON consumed by the real-service bootstrap so its
      // prerequisites cannot silently drift from the editor's validation.
      final fixture = [
        File('e2e/cinematic/profile-hours.json'),
        File('../../e2e/cinematic/profile-hours.json'),
      ].firstWhere((file) => file.existsSync());
      final hours =
          jsonDecode(fixture.readAsStringSync()) as Map<String, Object?>;
      final parsed = OpeningHours.fromJson(hours);
      expect(parsed.isValid, isTrue);
      expect(parsed.hasUnreadableEntries, isFalse);
      expect(parsed.hasTouchingWindows, isFalse);
      expect(parsed.overlaps(), isEmpty);
      expect(parsed.weekly.map((window) => window.dow).toSet(), {
        0,
        1,
        2,
        3,
        4,
        5,
        6,
      });
      expect(parsed.toJson(), hours);
      final repo = _FakeProfileRepo(
        profile: _profileJson(published: true, openingHours: hours),
        timezone: 'UTC',
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await _enterColor(tester, 'primary', '#211A16');
      await _enterColor(tester, 'accent', '#EAB082');
      await tester.pumpAndSettle();
      expect(_enabled(tester, const Key('storefront-save')), isTrue);
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {
        'primary_color': '#211a16',
        'accent_color': '#eab082',
      });
      expect(repo.profile!['opening_hours'], hours);
      expect(repo.profile!['primary_color'], '#211a16');
      expect(repo.profile!['accent_color'], '#eab082');
    });

    testWidgets(
      'cinematic old midnight-touching hours still block profile Save',
      (tester) async {
        final hours = {
          'weekly': [
            for (var dow = 0; dow < 7; dow++) ...[
              {'dow': dow, 'open': '00:00', 'close': '12:00'},
              {'dow': dow, 'open': '11:00', 'close': '00:00'},
            ],
          ],
          'exceptions': <Object?>[],
        };
        final parsed = OpeningHours.fromJson(hours);
        // The wire grammar permits these hours. The blocking issue is the
        // midnight touch on every weekday, distinct from advisory overlaps.
        expect(parsed.isValid, isTrue);
        expect(parsed.hasUnreadableEntries, isFalse);
        expect(parsed.touchingWindows(), hasLength(7));
        expect(parsed.overlaps(), hasLength(7));
        final repo = _FakeProfileRepo(
          profile: _profileJson(published: true, openingHours: hours),
          timezone: 'UTC',
        );
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await _enterColor(tester, 'primary', '#211A16');
        await _enterColor(tester, 'accent', '#EAB082');
        await tester.pumpAndSettle();
        expect(_enabled(tester, const Key('storefront-save')), isFalse);
        for (var dow = 0; dow < 7; dow++) {
          expect(
            find.byKey(Key('storefront-hours-touching-$dow')),
            findsOneWidget,
          );
        }
        expect(repo.saves, isEmpty);
        expect(repo.profile!['opening_hours'], hours);
      },
    );

    testWidgets('Q-038: touching periods in the DRAFT disable Save; merging '
        'them into one continuous period re-enables it', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      expect(_enabled(tester, const Key('storefront-save')), isTrue);
      // Build 09:00-12:00 + 12:00-23:00 through the section's own seam.
      final editor = tester.widget<OpeningHoursEditor>(
        find.byKey(const Key('storefront-hours')),
      );
      editor.onChanged(
        const OpeningHours(
          weekly: [
            WeeklyWindow(dow: 1, open: '09:00', close: '12:00'),
            WeeklyWindow(dow: 1, open: '12:00', close: '23:00'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-hours-touching-1')))
            .data,
        l10n.storefrontHoursTouchingError,
      );
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
      expect(repo.saves, isEmpty);
      // 12:01 is a separate period: allowed.
      editor.onChanged(
        const OpeningHours(
          weekly: [
            WeeklyWindow(dow: 1, open: '09:00', close: '12:00'),
            WeeklyWindow(dow: 1, open: '12:01', close: '23:00'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('storefront-hours-touching-1')),
        findsNothing,
      );
      expect(_enabled(tester, const Key('storefront-save')), isTrue);
      // The merged period: allowed, and saved exactly as entered.
      editor.onChanged(
        const OpeningHours(
          weekly: [WeeklyWindow(dow: 1, open: '09:00', close: '23:00')],
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect((repo.saves.single.patch['opening_hours']! as Map)['weekly'], [
        {'dow': 1, 'open': '09:00', 'close': '23:00'},
      ]);
    });

    testWidgets('Q-038: SAVED touching periods (accepted by the database) '
        'disable Publish with the card\'s own blocker and are never '
        'merged silently', (tester) async {
      final l10n = await _l10n();
      const touching = {
        'weekly': [
          {'dow': 1, 'open': '09:00', 'close': '12:00'},
          {'dow': 1, 'open': '12:00', 'close': '23:00'},
        ],
        'exceptions': <Object?>[],
      };
      final repo = _FakeProfileRepo(
        profile: _profileJson(openingHours: touching),
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      // The server's blockers are empty, yet Publish is disabled.
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);
      expect(find.byKey(const Key('storefront-ready')), findsNothing);
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('storefront-blocker-hours_touching')),
            )
            .data,
        l10n.storefrontBlockerHoursTouching,
      );
      expect(
        find.byKey(const Key('storefront-hours-touching-1')),
        findsOneWidget,
      );
      // Another field's save cannot go through while the error stands, and
      // nothing rewrote the stored value.
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
      expect(repo.saves, isEmpty);
      expect(repo.profile!['opening_hours'], touching);
      // Merge into one continuous period, save: Publish is enabled.
      tester
          .widget<OpeningHoursEditor>(find.byKey(const Key('storefront-hours')))
          .onChanged(
            const OpeningHours(
              weekly: [WeeklyWindow(dow: 1, open: '09:00', close: '23:00')],
            ),
          );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(
        find.byKey(const Key('storefront-blocker-hours_touching')),
        findsNothing,
      );
      expect(_enabled(tester, const Key('storefront-publish')), isTrue);
    });

    testWidgets('Q-038: a PUBLISHED storefront with saved touching periods is '
        'never shown as fully published', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: _profileJson(
          published: true,
          openingHours: const {
            'weekly': [
              {'dow': 1, 'open': '09:00', 'close': '12:00'},
              {'dow': 1, 'open': '12:00', 'close': '23:00'},
            ],
            'exceptions': <Object?>[],
          },
        ),
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.text(l10n.storefrontPublishedStatus), findsNothing);
      expect(
        find.text(l10n.storefrontPublishedIncompleteStatus),
        findsOneWidget,
      );
    });

    testWidgets('C10: a PUBLISHED storefront with unreadable hours is never '
        '"all requirements met"', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: _profileJson(
          published: true,
          openingHours: const {
            'weekly': [
              {'dow': 1, 'open': '09:00'},
            ],
          },
        ),
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-published-status')))
            .data,
        l10n.storefrontPublishedIncompleteStatus,
      );
      expect(find.text(l10n.storefrontPublishedChecksMet), findsNothing);
      expect(
        find.byKey(const Key('storefront-blocker-hours_unreadable')),
        findsOneWidget,
      );
      // The way out stays: Unpublish.
      expect(_enabled(tester, const Key('storefront-unpublish')), isTrue);
    });

    testWidgets('C9 / DASH-2: overlapping hours get an ADVISORY warning; '
        'Save is not blocked and sends them as they are', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(repo),
          pickTime: (context, initial) async => '16:00',
        ),
      );
      // Two windows on Monday: the seed never duplicates (09-17, 18-22).
      await _tap(tester, find.byKey(const Key('storefront-hours-add-1')));
      await _tap(tester, find.byKey(const Key('storefront-hours-add-1')));
      expect(find.byKey(const Key('storefront-hours-overlap-1')), findsNothing);
      // Move the second window's open to 16:00: it now overlaps 09-17.
      await _tap(tester, find.byKey(const Key('storefront-hours-open-1-1')));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-hours-overlap-1')))
            .data,
        l10n.storefrontHoursOverlapWarning,
      );
      expect(find.byKey(const Key('storefront-hours-invalid')), findsNothing);
      expect(_enabled(tester, const Key('storefront-save')), isTrue);
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.patch, {
        'opening_hours': {
          'weekly': [
            {'dow': 1, 'open': '09:00', 'close': '17:00'},
            {'dow': 1, 'open': '16:00', 'close': '22:00'},
          ],
          'exceptions': <Object?>[],
        },
      });
      // The saved (server-accepted) shape keeps its warning after the
      // re-read.
      expect(
        find.byKey(const Key('storefront-hours-overlap-1')),
        findsOneWidget,
      );
    });
  });

  group('DASH-1: the card\'s lifecycle', () {
    const owner = MembershipContext(
      id: 'm-1',
      organizationId: 'org-1',
      organizationName: 'Olive Group',
      restaurantId: _rest,
      restaurantName: 'Olive North',
      branchId: 'branch-1',
      branchName: 'Main hall',
      role: MembershipRole.orgOwner,
      status: 'active',
    );

    for (final locale in ['ar', 'he', 'en']) {
      testWidgets(
        'scrolled content Save stays accessible in real Settings ($locale)',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final content = content_fixture.ContentRepo();
          final profile = _FakeProfileRepo(profile: _profileJson(version: 3));
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: restoflowLocalizationsDelegates,
              supportedLocales: kSupportedLocales,
              home: Scaffold(
                body: RealSettingsView(
                  membership: owner,
                  currencyCode: 'ILS',
                  settingsRepository: _FakeSettings(),
                  storefrontSeams: StorefrontEditorSeams(
                    scopeIdentity: 'save-accessibility',
                    profileRepository: profile,
                    mediaRepository: _FakeMediaRepo(),
                    branchSource: _FakeBranches(),
                    sourceCatalog: _FakeSources(),
                    contentRepository: content,
                    contentCatalog: content_fixture.ContentCatalog(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          Future<void> reveal(Finder finder) async {
            await Scrollable.ensureVisible(
              tester.element(finder),
              alignment: 0.5,
            );
            await tester.pumpAndSettle();
            expect(finder.hitTestable(), findsOneWidget);
          }

          await _tapInSettings(
            tester,
            find.byKey(const Key('settings-quick-colors')),
          );
          final color = find.byKey(
            const Key('content-appearance.text_color-1'),
          );
          final advanced = find.byKey(
            const Key('content-appearance.text_color-advanced'),
          );
          await reveal(advanced);
          await tester.tap(advanced);
          await tester.pumpAndSettle();
          await reveal(color);
          await tester.enterText(color, '#fff1da');
          await tester.pumpAndSettle();
          final save = find.byKey(const Key('content-save'));
          await reveal(save);
          final copy = storefrontContentCopy(await _l10n(locale), 'save');
          expect(
            tester.semantics.simulatedAccessibilityTraversal(),
            contains(
              isSemantics(
                label: copy,
                isButton: true,
                isEnabled: true,
                isHidden: false,
              ),
            ),
          );
          await tester.tap(save);
          await tester.pumpAndSettle();
          expect(content.calls, hasLength(1));
          expect(
            content.calls.single.document.json['appearance'],
            containsPair('text_color', '#fff1da'),
          );
        },
      );
    }

    for (final hours in [false, true]) {
      testWidgets(
        'scrolling and searching retain the ${hours ? "hours" : "identity"} draft '
        'and the same-request Try again with no extra read',
        (tester) async {
          final l10n = await _l10n();
          tester.view.physicalSize = const Size(1200, 600);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);
          final repo = _FakeProfileRepo(profile: _profileJson())
            ..saveOverrides.add(
              const StorefrontWriteResult(
                StorefrontWriteStatus.uncertain,
                requestId: _retryId,
              ),
            );
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: restoflowLocalizationsDelegates,
              supportedLocales: kSupportedLocales,
              locale: const Locale('en'),
              home: Scaffold(
                body: RealSettingsView(
                  membership: owner,
                  currencyCode: 'ILS',
                  settingsRepository: _FakeSettings(),
                  storefrontSeams: _seams(repo),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          // Only opening an individual topic should issue a profile read.
          expect(
            find.byKey(const Key('storefront-section'), skipOffstage: false),
            findsNothing,
          );
          expect(repo.reads, 0);
          if (hours) {
            await _tapInSettings(
              tester,
              find.byKey(const Key('settings-quick-hours')),
            );
          } else {
            await _tapInSettings(
              tester,
              find.byKey(const Key('settings-group-site')),
            );
            await _tapInSettings(
              tester,
              find.byKey(const Key('settings-topic-identity')),
            );
          }
          final position = Scrollable.of(
            tester.element(find.byKey(const Key('storefront-section'))),
          ).position;
          expect(repo.reads, 1);

          // The typed field and weekly schedule now have separate save actions.
          if (hours) {
            await _tapInSettings(
              tester,
              find.byKey(const Key('storefront-hours-add-1')),
            );
          } else {
            final tagline = find.byKey(const Key('storefront-tagline'));
            await tester.ensureVisible(tagline);
            await tester.pumpAndSettle();
            await tester.enterText(tagline, 'Fresh pasta');
            await tester.pumpAndSettle();
          }
          await _tapInSettings(
            tester,
            find.byKey(const Key('storefront-save')),
          );
          expect(find.text(l10n.storefrontErrorUncertain), findsOneWidget);
          expect(
            find.byKey(const Key('storefront-save-retry')),
            findsOneWidget,
          );
          // No text field keeps focus (a focused field would keep its list child
          // alive by itself and hide the bug): this is the hours-editing case.
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          expect(
            FocusManager.instance.primaryFocus?.context?.widget,
            isNot(isA<EditableText>()),
          );
          final reads = repo.reads;
          final there = position.pixels;

          // Search puts the editor offstage. Its unknown outcome must remain
          // associated with the original request, even after losing focus.
          position.jumpTo(0);
          final search = find.byKey(const Key('settings-search'));
          await tester.enterText(search, 'hours');
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('storefront-section')), findsNothing);
          expect(find.text(l10n.adminSettingsTitle), findsOneWidget);
          await tester.enterText(search, '');
          await tester.pumpAndSettle();
          position.jumpTo(there);
          await tester.pumpAndSettle();
          expect(repo.reads, reads, reason: 'no extra read');
          if (!hours) {
            expect(
              tester
                  .widget<TextField>(
                    find.byKey(
                      const Key('storefront-tagline'),
                      skipOffstage: false,
                    ),
                  )
                  .controller!
                  .text,
              'Fresh pasta',
            );
          }
          expect(
            find.byKey(const Key('storefront-unsaved'), skipOffstage: false),
            findsOneWidget,
          );
          final retry = find.byKey(
            const Key('storefront-save-retry'),
            skipOffstage: false,
          );
          expect(retry, findsOneWidget);
          if (hours) {
            expect(
              find.byKey(
                const Key('storefront-hours-open-1-0'),
                skipOffstage: false,
              ),
              findsOneWidget,
              reason: 'the picker-driven hours draft is kept',
            );
          }
          // The kept handle still replays THE SAME request.
          await _tapInSettings(tester, retry);
          expect(repo.saves, hasLength(2));
          expect(repo.saves[1].requestId, _retryId);
          expect(repo.saves[1].patch, repo.saves[0].patch);
          expect(repo.saves[1].patch, {
            if (!hours) 'tagline': 'Fresh pasta',
            if (hours)
              'opening_hours': {
                'weekly': [
                  {'dow': 1, 'open': '09:00', 'close': '17:00'},
                ],
                'exceptions': <Object?>[],
              },
          });
        },
      );
    }

    testWidgets('another membership / restaurant identity drops the draft and '
        'the pending Try again, and starts from a fresh read', (tester) async {
      final l10n = await _l10n();
      final repoA =
          _FakeProfileRepo(profile: _profileJson(displayName: 'Tenant A'))
            ..saveOverrides.add(
              const StorefrontWriteResult(
                StorefrontWriteStatus.uncertain,
                requestId: _retryId,
              ),
            );
      final repoB = _FakeProfileRepo(
        profile: _profileJson(displayName: 'Tenant B'),
      );
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repoA, identity: 'm-a|org-a|rest-a')),
      );
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Draft of A',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(find.byKey(const Key('storefront-save-retry')), findsOneWidget);

      // The same identity (a rebuilt seams object) keeps the draft...
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repoA, identity: 'm-a|org-a|rest-a')),
      );
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);

      // ...another identity never shows it.
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repoB, identity: 'm-b|org-b|rest-b')),
      );
      expect(repoB.reads, 1, reason: 'a fresh read of the new identity');
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-display-name')))
            .controller!
            .text,
        'Tenant B',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .controller!
            .text,
        isEmpty,
      );
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      expect(find.byKey(const Key('storefront-save-retry')), findsNothing);
      expect(find.text(l10n.storefrontErrorUncertain), findsNothing);
      expect(repoB.saves, isEmpty);
    });

    testWidgets('a read of the previous identity still in flight never lands '
        'in the new one', (tester) async {
      final gated = _GatedRepo(profile: _profileJson(displayName: 'Tenant A'));
      final repoB = _FakeProfileRepo(
        profile: _profileJson(displayName: 'Tenant B'),
      );
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      Widget app(StorefrontEditorSeams seams) => MaterialApp(
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(child: StorefrontSection(seams: seams)),
        ),
      );
      await tester.pumpWidget(app(_seams(gated, identity: 'a')));
      await tester.pump();
      await tester.pumpWidget(app(_seams(repoB, identity: 'b')));
      await tester.pumpAndSettle();
      gated.gate.complete();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-display-name')))
            .controller!
            .text,
        'Tenant B',
      );
      expect(find.text('Tenant A'), findsNothing);
    });
  });

  group('outcomes', () {
    testWidgets('version_conflict reloads the authority (no silent merge)', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      // Someone else saves first.
      repo.profile = _profileJson(displayName: 'Roma Downtown', version: 2);
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Mine',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.expectedVersion, 1);
      expect(find.text(l10n.storefrontErrorConflict), findsOneWidget);
      // The draft now shows THEIR state; our unsaved edit was not applied.
      final name = tester.widget<TextField>(
        find.byKey(const Key('storefront-display-name')),
      );
      expect(name.controller!.text, 'Roma Downtown');
      final tagline = tester.widget<TextField>(
        find.byKey(const Key('storefront-tagline')),
      );
      expect(tagline.controller!.text, isEmpty);
      // The next save uses the reloaded version.
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Mine again',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.last.expectedVersion, 2);
    });

    testWidgets('a save whose re-read fails locks editing until a reload '
        '(never a second save from the old version)', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      repo.readOverrides.add(const StorefrontProfileRead.unavailable());
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.single.expectedVersion, 1);
      expect(repo.profile!['version'], 2, reason: 'the write committed');
      expect(find.text(l10n.storefrontSaved), findsOneWidget);
      expect(find.byKey(const Key('storefront-stale')), findsOneWidget);
      expect(find.text(l10n.storefrontStaleNote), findsOneWidget);
      // No false "unsaved changes"; Save, Publish and the fields are locked.
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .enabled,
        isFalse,
      );
      // Reload shows the authority and unlocks editing.
      await _tap(tester, find.byKey(const Key('storefront-reload')));
      expect(find.byKey(const Key('storefront-stale')), findsNothing);
      final tagline = tester.widget<TextField>(
        find.byKey(const Key('storefront-tagline')),
      );
      expect(tagline.controller!.text, 'Fresh');
      expect(tagline.enabled, isTrue);
      expect(_enabled(tester, const Key('storefront-publish')), isTrue);
      expect(repo.saves, hasLength(1));
    });

    testWidgets('publish whose re-read fails: locked, never a second press '
        'that reads as someone else\'s conflict', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      repo.readOverrides.add(const StorefrontProfileRead.unavailable());
      await _tap(tester, find.byKey(const Key('storefront-publish')));
      await tester.tap(
        find.byKey(const Key('storefront-publish-confirm-action')),
      );
      await tester.pumpAndSettle();
      expect(repo.saves.single.patch, {'is_published': true});
      expect(find.byKey(const Key('storefront-stale')), findsOneWidget);
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);
      await _tap(tester, find.byKey(const Key('storefront-reload')));
      expect(find.text(l10n.storefrontPublishedStatus), findsOneWidget);
      expect(repo.saves, hasLength(1));
    });

    testWidgets('a conflict whose re-read fails says so, and locks too', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      repo.profile = _profileJson(displayName: 'Roma Downtown', version: 2);
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Mine',
      );
      await tester.pumpAndSettle();
      repo.readOverrides.add(const StorefrontProfileRead.unavailable());
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(
        find.text(l10n.storefrontErrorConflictNotReloaded),
        findsOneWidget,
      );
      expect(find.text(l10n.storefrontErrorConflict), findsNothing);
      expect(find.byKey(const Key('storefront-stale')), findsOneWidget);
      expect(_enabled(tester, const Key('storefront-save')), isFalse);
      await _tap(tester, find.byKey(const Key('storefront-reload')));
      final name = tester.widget<TextField>(
        find.byKey(const Key('storefront-display-name')),
      );
      expect(name.controller!.text, 'Roma Downtown');
      expect(find.byKey(const Key('storefront-stale')), findsNothing);
    });

    testWidgets('uncertain: Try again replays the SAME request', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..saveOverrides.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.uncertain,
            requestId: _retryId,
          ),
        );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(find.text(l10n.storefrontErrorUncertain), findsOneWidget);
      // The draft is kept (nothing is known).
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('storefront-save-retry')));
      expect(repo.saves, hasLength(2));
      expect(repo.saves[1].requestId, _retryId);
      expect(repo.saves[1].expectedVersion, repo.saves[0].expectedVersion);
      expect(repo.saves[1].patch, repo.saves[0].patch);
      expect(find.text(l10n.storefrontSaved), findsOneWidget);
    });

    testWidgets('uncertain: Try again disappears once the draft changes', (
      tester,
    ) async {
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..saveOverrides.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.uncertain,
            requestId: _retryId,
          ),
        );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(find.byKey(const Key('storefront-tagline')), 'A');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(find.byKey(const Key('storefront-save-retry')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('storefront-tagline')), 'B');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('storefront-save-retry')), findsNothing);
    });

    testWidgets('Discard after an unknown outcome re-reads the authority, '
        'never the cached pre-save profile', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..saveOverrides.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.uncertain,
            requestId: _retryId,
          ),
        );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(find.text(l10n.storefrontErrorUncertain), findsOneWidget);
      // The lost write DID commit.
      repo.profile = {..._profileJson(version: 2), 'tagline': 'Fresh'};
      final reads = repo.reads;
      await _tap(tester, find.byKey(const Key('storefront-discard')));
      expect(repo.reads, reads + 1);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .controller!
            .text,
        'Fresh',
      );
      expect(find.text(l10n.storefrontDiscardReloaded), findsOneWidget);
      expect(find.text(l10n.storefrontErrorUncertain), findsNothing);
      expect(find.byKey(const Key('storefront-save-retry')), findsNothing);
      expect(find.byKey(const Key('storefront-unsaved')), findsNothing);
      // The next save goes out from the AUTHORITATIVE version: no conflict
      // blamed on "someone else" for the manager's own write.
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresher',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      expect(repo.saves.last.expectedVersion, 2);
      expect(find.text(l10n.storefrontSaved), findsOneWidget);
      expect(find.text(l10n.storefrontErrorConflict), findsNothing);
    });

    testWidgets('Discard after an unknown outcome whose re-read fails: '
        'nothing is discarded and the same-request Try again stays', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..saveOverrides.add(
          const StorefrontWriteResult(
            StorefrontWriteStatus.uncertain,
            requestId: _retryId,
          ),
        );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await tester.enterText(
        find.byKey(const Key('storefront-tagline')),
        'Fresh',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('storefront-save')));
      repo.readOverrides.add(const StorefrontProfileRead.unavailable());
      await _tap(tester, find.byKey(const Key('storefront-discard')));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('storefront-tagline')))
            .controller!
            .text,
        'Fresh',
      );
      expect(find.text(l10n.storefrontDiscardNotReloaded), findsOneWidget);
      expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('storefront-save-retry')));
      expect(repo.saves, hasLength(2));
      expect(repo.saves[1].requestId, _retryId);
      expect(repo.saves[1].expectedVersion, repo.saves[0].expectedVersion);
      expect(repo.saves[1].patch, repo.saves[0].patch);
      expect(find.text(l10n.storefrontSaved), findsOneWidget);
    });

    testWidgets('each typed failure has its own honest message', (
      tester,
    ) async {
      final l10n = await _l10n();
      final cases = <StorefrontWriteResult, String>{
        const StorefrontWriteResult(StorefrontWriteStatus.denied):
            l10n.storefrontErrorDenied,
        const StorefrontWriteResult(StorefrontWriteStatus.unavailable):
            l10n.storefrontErrorUnavailable,
        const StorefrontWriteResult(StorefrontWriteStatus.notCommitted):
            l10n.storefrontErrorNotCommitted,
        const StorefrontWriteResult(
          StorefrontWriteStatus.invalid,
          reason: 'slug_taken',
        ): l10n.storefrontReasonSlugTaken,
        const StorefrontWriteResult(
          StorefrontWriteStatus.invalid,
          reason: 'opening_hours_invalid',
        ): l10n.storefrontReasonOpeningHoursInvalid,
      };
      for (final entry in cases.entries) {
        final repo = _FakeProfileRepo(profile: _profileJson())
          ..saveOverrides.add(entry.key);
        await _pump(
          tester,
          StorefrontSection(key: UniqueKey(), seams: _seams(repo)),
        );
        await tester.enterText(
          find.byKey(const Key('storefront-tagline')),
          'x',
        );
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('storefront-save')));
        expect(find.text(entry.value), findsOneWidget, reason: '${entry.key}');
        // Nothing is known to have changed: the draft is kept.
        expect(find.byKey(const Key('storefront-unsaved')), findsOneWidget);
      }
    });

    testWidgets(
      'publish_precondition lists the codes and offers unpublish-and-save',
      (tester) async {
        final l10n = await _l10n();
        final repo = _FakeProfileRepo(profile: _profileJson(published: true))
          ..saveOverrides.add(
            const StorefrontWriteResult(
              StorefrontWriteStatus.invalid,
              reason: 'publish_precondition',
              blockers: ['hours_missing', 'timezone_missing'],
            ),
          );
        await _pump(tester, StorefrontSection(seams: _seams(repo)));
        await tester.enterText(
          find.byKey(const Key('storefront-tagline')),
          'New',
        );
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('storefront-save')));
        expect(
          find.text(l10n.storefrontReasonPublishPrecondition),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('storefront-banner-blocker-hours_missing')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('storefront-banner-blocker-timezone_missing')),
          findsOneWidget,
        );
        expect(find.text(l10n.storefrontBlockerHoursMissing), findsOneWidget);

        await _tap(tester, find.byKey(const Key('storefront-unpublish-save')));
        expect(
          find.byKey(const Key('storefront-unpublish-save-confirm')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('storefront-unpublish-save-confirm-action')),
        );
        await tester.pumpAndSettle();
        expect(repo.saves.last.patch, {
          'tagline': 'New',
          'is_published': false,
        });
        expect(find.text(l10n.storefrontUnpublishedStatus), findsOneWidget);
      },
    );
  });

  group('publishing', () {
    testWidgets('blockers are listed and Publish is disabled', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: _profileJson(),
        blockers: const ['timezone_missing', 'no_live_item', 'future_code'],
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.text(l10n.storefrontBlockerTimezoneMissing), findsOneWidget);
      expect(find.text(l10n.storefrontBlockerNoLiveItem), findsOneWidget);
      expect(
        find.text(l10n.storefrontBlockerUnknown('future_code')),
        findsOneWidget,
      );
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);
      expect(
        find.byKey(const Key('storefront-publish-needs-blockers')),
        findsOneWidget,
      );
    });

    testWidgets('published, but the public read answers not_found: never '
        'called "public"', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: _profileJson(published: true),
        blockers: const ['currency_not_ils'],
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-published-status')))
            .data,
        l10n.storefrontPublishedOfflineStatus,
      );
      expect(find.text(l10n.storefrontPublishedStatus), findsNothing);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-blockers-title')))
            .data,
        l10n.storefrontBlockersTitlePublished,
      );
      expect(find.text(l10n.storefrontBlockersTitle), findsNothing);
      expect(find.text(l10n.storefrontBlockerCurrencyNotIls), findsOneWidget);
      // The way out stays: Unpublish.
      expect(_enabled(tester, const Key('storefront-unpublish')), isTrue);
    });

    testWidgets('published: each blocker changes the status honestly', (
      tester,
    ) async {
      final l10n = await _l10n();
      final cases = <List<String>, String>{
        const ['branch_missing']: l10n.storefrontPublishedOfflineStatus,
        const ['timezone_missing']: l10n.storefrontPublishedOfflineStatus,
        const ['tax_not_exclusive', 'no_live_item']:
            l10n.storefrontPublishedOfflineStatus,
        const ['no_live_item']: l10n.storefrontPublishedIncompleteStatus,
        const ['hours_missing']: l10n.storefrontPublishedIncompleteStatus,
        const ['future_code']: l10n.storefrontPublishedUncheckedStatus,
        const <String>[]: l10n.storefrontPublishedStatus,
      };
      for (final entry in cases.entries) {
        final repo = _FakeProfileRepo(
          profile: _profileJson(published: true),
          blockers: entry.key,
        );
        await _pump(
          tester,
          StorefrontSection(key: UniqueKey(), seams: _seams(repo)),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('storefront-published-status')),
              )
              .data,
          entry.value,
          reason: '${entry.key}',
        );
        if (entry.key.isEmpty) {
          // Already published: never "Ready to publish".
          expect(
            tester.widget<Text>(find.byKey(const Key('storefront-ready'))).data,
            l10n.storefrontPublishedChecksMet,
          );
          expect(find.text(l10n.storefrontReadyToPublish), findsNothing);
        }
      }
    });

    testWidgets('C11 / OQ-3 / DASH-5: "Published" never claims "public"; the '
        'availability note says what publishing does not guarantee', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson(published: true));
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-status-label')))
            .data,
        l10n.storefrontStatusLabel,
      );
      final status = tester
          .widget<Text>(find.byKey(const Key('storefront-published-status')))
          .data!;
      expect(status, l10n.storefrontPublishedStatus);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-availability-note')))
            .data,
        l10n.storefrontPublishedAvailabilityNote,
      );
      // The copy itself: no "public" claim for a published status, and the
      // publish confirmation no longer promises visibility right away.
      for (final code in ['en', 'ar', 'he']) {
        final t = await _l10n(code);
        expect(
          t.storefrontPublishedStatus,
          isNot(t.storefrontUnpublishedStatus),
        );
      }
      for (final s in [
        l10n.storefrontPublishedStatus,
        l10n.storefrontPublishedIncompleteStatus,
      ]) {
        expect(s.toLowerCase(), isNot(contains('public')), reason: s);
        expect(s.toLowerCase(), isNot(contains('online')), reason: s);
      }
      for (final s in [
        l10n.storefrontPublishedAvailabilityNote,
        l10n.storefrontBranchSuspendedNote,
      ]) {
        expect(s, contains('suspended'), reason: s);
      }
      expect(l10n.storefrontPublishConfirmBody, startsWith('Once'));
    });

    testWidgets('C11: not published = no availability note', (tester) async {
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(_FakeProfileRepo(profile: _profileJson())),
        ),
      );
      expect(
        find.byKey(const Key('storefront-availability-note')),
        findsNothing,
      );
      expect(find.byKey(const Key('storefront-status-label')), findsOneWidget);
    });

    // DASH-V-2: the note belongs to EVERY published state. The C11 test above
    // pins it for the clean "Published." status only, so a note shown only
    // while nothing needs fixing would still pass there (only the 360 px
    // layout run would notice). The blocker states are exactly where the
    // manager most needs to read that "published" is not "available".
    testWidgets('DASH-V-2: published but OFFLINE (a blocker hides the page) '
        'still shows the availability note, under a status that is not '
        '"Published." and never says "public"', (tester) async {
      final l10n = await _l10n();
      for (final blockers in const [
        ['currency_not_ils'],
        ['branch_missing'],
        // A hiding blocker wins over a page-online one.
        ['tax_not_exclusive', 'no_live_item'],
      ]) {
        final repo = _FakeProfileRepo(
          profile: _profileJson(published: true),
          blockers: blockers,
        );
        await _pump(
          tester,
          StorefrontSection(key: UniqueKey(), seams: _seams(repo)),
        );
        _expectPublishedWithNote(
          tester,
          l10n,
          status: l10n.storefrontPublishedOfflineStatus,
          reason: '$blockers',
        );
        expect(
          tester
              .widget<TextButton>(find.byKey(const Key('storefront-copy-link')))
              .onPressed,
          isNull,
        );
        // The way out stays: Unpublish.
        expect(_enabled(tester, const Key('storefront-unpublish')), isTrue);
      }
    });

    testWidgets('DASH-V-2: published but INCOMPLETE (server blockers, or '
        'saved hours this editor cannot read) still shows the availability '
        'note, under a status that is not "Published." and never says '
        '"public"', (tester) async {
      final l10n = await _l10n();
      final cases = <String, _FakeProfileRepo>{
        'no_live_item': _FakeProfileRepo(
          profile: _profileJson(published: true),
          blockers: const ['no_live_item'],
        ),
        'hours_missing': _FakeProfileRepo(
          profile: _profileJson(published: true),
          blockers: const ['hours_missing'],
        ),
        'no_live_item + hours_missing': _FakeProfileRepo(
          profile: _profileJson(published: true),
          blockers: const ['no_live_item', 'hours_missing'],
        ),
        // No SERVER blocker at all: the card's own hours_unreadable makes it
        // incomplete.
        'unreadable hours': _FakeProfileRepo(
          profile: _profileJson(
            published: true,
            openingHours: const {
              'weekly': [
                {'dow': 1, 'open': '09:00'},
              ],
            },
          ),
        ),
      };
      for (final entry in cases.entries) {
        await _pump(
          tester,
          StorefrontSection(key: UniqueKey(), seams: _seams(entry.value)),
        );
        _expectPublishedWithNote(
          tester,
          l10n,
          status: l10n.storefrontPublishedIncompleteStatus,
          reason: entry.key,
        );
        expect(find.text(l10n.storefrontPublishedChecksMet), findsNothing);
        expect(_enabled(tester, const Key('storefront-unpublish')), isTrue);
      }
    });

    testWidgets('C11 / DASH-3: a suspended branch is marked in the picker, and '
        'choosing it says the storefront is then unavailable', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson(published: true));
      await _pump(
        tester,
        StorefrontSection(seams: _seams(repo, branches: _SuspendedBranches())),
      );
      // The saved branch (A) is active: no note.
      expect(
        find.byKey(const Key('storefront-branch-suspended')),
        findsNothing,
      );
      await _tap(tester, find.byKey(const Key('storefront-branch')));
      expect(
        find.text(l10n.storefrontBranchSuspendedOption('Harbor')),
        findsWidgets,
      );
      expect(find.text('Downtown'), findsWidgets);
      await tester.tap(
        find.text(l10n.storefrontBranchSuspendedOption('Harbor')).last,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('storefront-branch-suspended')))
            .data,
        l10n.storefrontBranchSuspendedNote,
      );
      // A saved suspended branch shows it on load too.
      final saved = _FakeProfileRepo(
        profile: {..._profileJson(), 'storefront_branch_id': _branchB},
      );
      await _pump(
        tester,
        StorefrontSection(
          key: UniqueKey(),
          seams: _seams(saved, branches: _SuspendedBranches()),
        ),
      );
      expect(
        find.byKey(const Key('storefront-branch-suspended')),
        findsOneWidget,
      );
    });

    testWidgets('unpublished: the heading still reads "before you can '
        'publish"', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(
        profile: _profileJson(),
        blockers: const ['currency_not_ils'],
      );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.text(l10n.storefrontUnpublishedStatus), findsOneWidget);
      expect(find.text(l10n.storefrontBlockersTitle), findsOneWidget);
      expect(find.text(l10n.storefrontBlockersTitlePublished), findsNothing);
    });

    testWidgets('Publish is disabled while there are unsaved edits', (
      tester,
    ) async {
      await _pump(
        tester,
        StorefrontSection(
          seams: _seams(_FakeProfileRepo(profile: _profileJson())),
        ),
      );
      expect(_enabled(tester, const Key('storefront-publish')), isTrue);
      await tester.enterText(find.byKey(const Key('storefront-tagline')), 'x');
      await tester.pumpAndSettle();
      expect(_enabled(tester, const Key('storefront-publish')), isFalse);
      expect(
        find.byKey(const Key('storefront-publish-needs-save')),
        findsOneWidget,
      );
    });

    testWidgets('publish: confirmation, then ONLY the server state is shown', (
      tester,
    ) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson());
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.text(l10n.storefrontUnpublishedStatus), findsOneWidget);

      await _tap(tester, find.byKey(const Key('storefront-publish')));
      expect(
        find.byKey(const Key('storefront-publish-confirm')),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.adminCancel));
      await tester.pumpAndSettle();
      expect(repo.saves, isEmpty);

      await _tap(tester, find.byKey(const Key('storefront-publish')));
      await tester.tap(
        find.byKey(const Key('storefront-publish-confirm-action')),
      );
      await tester.pumpAndSettle();
      expect(repo.saves.single.patch, {'is_published': true});
      expect(repo.saves.single.expectedVersion, 1);
      expect(find.text(l10n.storefrontPublishedStatus), findsOneWidget);
      expect(find.byKey(const Key('storefront-unpublish')), findsOneWidget);
    });

    testWidgets('an ok answer is NOT shown as published until the re-read '
        'says so', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson())
        ..saveOverrides.add(
          const StorefrontWriteResult(StorefrontWriteStatus.ok, version: 2),
        );
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      await _tap(tester, find.byKey(const Key('storefront-publish')));
      await tester.tap(
        find.byKey(const Key('storefront-publish-confirm-action')),
      );
      await tester.pumpAndSettle();
      // The (overridden) write did not change the fake server: the re-read
      // still says unpublished, and that is what is shown.
      expect(find.text(l10n.storefrontUnpublishedStatus), findsOneWidget);
      expect(find.text(l10n.storefrontPublishedStatus), findsNothing);
    });

    testWidgets('unpublish: confirmation; the profile is kept', (tester) async {
      final l10n = await _l10n();
      final repo = _FakeProfileRepo(profile: _profileJson(published: true));
      await _pump(tester, StorefrontSection(seams: _seams(repo)));
      expect(find.text(l10n.storefrontPublishedStatus), findsOneWidget);
      await _tap(tester, find.byKey(const Key('storefront-unpublish')));
      expect(
        find.byKey(const Key('storefront-unpublish-confirm')),
        findsOneWidget,
      );
      expect(find.text(l10n.storefrontUnpublishConfirmBody), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('storefront-unpublish-confirm-action')),
      );
      await tester.pumpAndSettle();
      expect(repo.saves.single.patch, {'is_published': false});
      expect(find.text(l10n.storefrontUnpublishedStatus), findsOneWidget);
      expect(find.byKey(const Key('storefront-slug-readonly')), findsOneWidget);
    });
  });

  group('copy registries', () {
    test(
      'every writer reason and blocker has its own localized copy',
      () async {
        for (final code in ['en', 'ar', 'he']) {
          final l10n = await _l10n(code);
          final reasons = {
            for (final r in kStorefrontInvalidReasons)
              storefrontReasonMessage(l10n, r),
          };
          expect(reasons, hasLength(kStorefrontInvalidReasons.length));
          expect(
            reasons.contains(storefrontReasonMessage(l10n, 'x_unknown')),
            isFalse,
          );
          final blockers = {
            for (final b in kStorefrontPublishBlockers)
              storefrontBlockerLabel(l10n, b),
          };
          expect(blockers, hasLength(kStorefrontPublishBlockers.length));
          expect(
            storefrontBlockerLabel(l10n, 'x_unknown'),
            contains('x_unknown'),
          );
        }
      },
    );
  });

  group('Settings placement', () {
    Finder branding(AppLocalizations l10n) => find.descendant(
      of: find.byType(RestaurantLogoSection),
      matching: find.text(l10n.brandingSectionTitle),
    );
    const placementMember = MembershipContext(
      id: 'm-1',
      organizationId: 'org-1',
      organizationName: 'Olive Group',
      restaurantId: 'rest-1',
      restaurantName: 'Olive North',
      branchId: 'branch-1',
      branchName: 'Main hall',
      role: MembershipRole.manager,
      status: 'active',
    );

    testWidgets(
      'RealSettingsView separates receipt branding from site editing',
      (tester) async {
        final l10n = await _l10n();
        tester.view.physicalSize = const Size(1200, 5000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        const membership = MembershipContext(
          id: 'm-1',
          organizationId: 'org-1',
          organizationName: 'Olive Group',
          restaurantId: 'rest-1',
          restaurantName: 'Olive North',
          branchId: 'branch-1',
          branchName: 'Main hall',
          role: MembershipRole.manager,
          status: 'active',
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: restoflowLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            locale: const Locale('en'),
            // STOREFRONT-PRODUCTION-ENABLE-001: the card exists only with
            // seams (an enabled build outside platform support mode).
            home: Scaffold(
              body: RealSettingsView(
                membership: membership,
                storefrontSeams: _seams(
                  _FakeProfileRepo(profile: _profileJson()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final storefront = find.byKey(const Key('storefront-section'));
        expect(storefront, findsNothing);
        await _tapInSettings(
          tester,
          find.byKey(const Key('settings-quick-logo')),
        );
        expect(branding(l10n), findsOneWidget);
        expect(storefront, findsNothing);
        await _tapInSettings(
          tester,
          find.byKey(const Key('settings-group-site')),
        );
        await _tapInSettings(
          tester,
          find.byKey(const Key('settings-topic-identity')),
        );
        expect(storefront, findsOneWidget);
        expect(
          find.byKey(const Key('storefront-display-name')),
          findsOneWidget,
        );
        expect(branding(l10n), findsNothing);
        expect(find.text(l10n.storefrontUnavailableNote), findsNothing);
      },
    );

    testWidgets('RealSettingsView shows NO Storefront card without seams '
        '(STOREFRONT-PRODUCTION-ENABLE-001)', (tester) async {
      final l10n = await _l10n();
      tester.view.physicalSize = const Size(1200, 5000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: restoflowLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          locale: const Locale('en'),
          home: const Scaffold(
            body: RealSettingsView(membership: placementMember),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings-group-site')), findsNothing);
      expect(find.byKey(const Key('settings-quick-hours')), findsNothing);
      await _tapInSettings(
        tester,
        find.byKey(const Key('settings-quick-logo')),
      );
      expect(branding(l10n), findsOneWidget);
      expect(find.byKey(const Key('storefront-section')), findsNothing);
      expect(find.byKey(const Key('storefront-unavailable')), findsNothing);
      expect(find.text(l10n.storefrontUnavailableNote), findsNothing);
    });
  });
}
