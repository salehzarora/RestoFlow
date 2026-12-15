import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../admin/settings_topic.dart';
import 'storefront_background_upload.dart';
import 'storefront_background_publisher.dart';
import 'storefront_content_models.dart';
import 'storefront_content_repository.dart';
import 'storefront_content_unicode.dart' as unicode;
import 'storefront_copy.dart';
import 'storefront_color_picker.dart';
import 'storefront_media_publisher.dart';
import 'storefront_models.dart';
import 'storefront_sources.dart';
import 'storefront_scene_preset_dialog.dart';
import 'storefront_settings_group.dart';
import 'storefront_settings_guard.dart';
import 'storefront_site_theme_preview.dart';
import 'storefront_menu_banner_editor.dart';
import 'storefront_banner_preview_data.dart';
import 'storefront_welcome_video_library.dart';
import 'storefront_welcome_video_models.dart';
import 'storefront_welcome_video_editor.dart';
import 'storefront_welcome_video_publisher.dart';
import 'storefront_welcome_video_upload.dart';

/// A read acknowledgment from the actual parent editor. A completed Future is
/// not evidence that the profile and its media were both refreshed.
class StorefrontContentRefresh {
  const StorefrontContentRefresh({
    required this.profileRead,
    required this.mediaRead,
    this.version,
    this.branchId,
  });
  const StorefrontContentRefresh.unavailable()
    : profileRead = false,
      mediaRead = false,
      version = null,
      branchId = null;
  final bool profileRead, mediaRead;
  final int? version;
  final String? branchId;
  bool get isReady =>
      profileRead && mediaRead && version != null && branchId != null;
}

typedef StorefrontWelcomeImageBuilder =
    Widget Function({
      required bool enabled,
      required bool contentDirty,
      required Future<bool> Function() prepareSave,
    });

/// One complete content draft, owned by the existing membership/restaurant
/// editor identity. The server read controls access; no role test authorizes it.
class StorefrontContentSection extends StatefulWidget {
  const StorefrontContentSection({
    required this.repository,
    required this.catalog,
    required this.profileVersion,
    required this.savedBranchId,
    required this.onRefresh,
    required this.onDraftChanged,
    required this.onBusyChanged,
    this.topic,
    this.profileMediaEditor,
    this.enabled = true,
    this.colorSample = const StorefrontColorSample(),
    this.publisher,
    this.backgroundUpload,
    this.backgroundPublisher,
    this.sources,
    this.reloadSources,
    this.publicUrlFor,
    this.welcomeImageEditor,
    this.bannerPreviewProfile,
    this.bannerPreviewLogoUrl,
    this.loadBannerPreview,
    super.key,
  });
  final StorefrontContentRepository repository;
  final SettingsTopic? topic;
  final Widget? profileMediaEditor;
  final StorefrontContentCatalog? catalog;
  final int profileVersion;
  final String savedBranchId;
  final Future<StorefrontContentRefresh> Function() onRefresh;
  final ValueChanged<bool> onDraftChanged, onBusyChanged;
  final bool enabled;
  final StorefrontColorSample colorSample;
  final StorefrontMediaPublisher? publisher;
  final StorefrontBackgroundUpload? backgroundUpload;
  final StorefrontBackgroundPublisher? backgroundPublisher;
  final StorefrontSourceOptions? sources;
  final Future<StorefrontSourceOptions> Function()? reloadSources;
  final Uri Function(String)? publicUrlFor;

  /// The photo picker can stage an image while content is dirty. Preparing an
  /// explicit image save serializes the two writers of the same CAS version.
  final StorefrontWelcomeImageBuilder? welcomeImageEditor;

  // Presentation-only context; content/profile saves remain independent.
  final StorefrontProfile? bannerPreviewProfile;
  final Uri? bannerPreviewLogoUrl;
  final Future<Map<String, dynamic>?> Function()? loadBannerPreview;
  @override
  State<StorefrontContentSection> createState() => _ContentState();
}

class _ContentState extends State<StorefrontContentSection>
    with StorefrontDraft<StorefrontContentSection> {
  // The parent's CAS writer lock can intentionally outlive a request. An
  // uncertain response still needs a warning, but must not trap navigation.
  @override
  bool get writing => (_busy && _read != null) || _welcomeVideoBusy;
  @override
  bool get hasDraft => _dirty;
  @override
  bool get uncertain =>
      _bindingHold ||
      _pending != null ||
      _pendingPublish != null ||
      _confirmedSave != null ||
      _confirmedPublish != null;

  Map<String, IconData> get _mediaTabs => {
    'welcomePageTitle': Icons.image_outlined,
    'menuBannerTitle': Icons.panorama_outlined,
    'backgroundAndScene': Icons.wallpaper_outlined,
    'publishedImages': Icons.photo_library_outlined,
    if (widget.profileMediaEditor != null)
      'websiteLogo': Icons.storefront_outlined,
  };
  String get _initialTab => switch (widget.topic) {
    SettingsTopic.banner => 'menuBannerTitle',
    SettingsTopic.media when widget.profileMediaEditor != null => 'websiteLogo',
    _ => 'welcomePageTitle',
  };
  late String _activeTab = _initialTab;
  bool get _mediaPage => widget.topic?.opensSiteMedia ?? false;

  // A tab switch never disposes upload handles or starts a second save path.
  Widget _mediaTab(String id, Widget child) => !_mediaPage
      ? child
      : Visibility(
          key: ValueKey('content-pane-$id'),
          visible: id == _activeTab,
          maintainState: true,
          child: child,
        );

  bool _shows(SettingsTopic topic) =>
      widget.topic == null || widget.topic == topic;
  StorefrontContentRead? _read;
  StorefrontContentCatalogData? _catalog;
  StorefrontContentMediaList? _media;
  List<StorefrontWelcomeVideoMedia>? _welcomeVideos;
  bool _welcomeVideoBusy = false;
  int _videoLoadGeneration = 0;
  Map<String, dynamic>? _draft;
  StorefrontContentAttempt? _pending;
  StorefrontContentAttempt? _confirmedSave;
  final _headline = TextEditingController(),
      _selection = TextEditingController();
  final _appearanceColors = <String, TextEditingController>{};
  bool _busy = false, _dirty = false, _stale = false;
  bool _uploadingBackground = false;
  bool _preparingBackgroundQuality = false;
  ({
    String mediaId,
    String requestId,
    int? baseRung,
    StorefrontBackgroundCursor? cursor,
    StorefrontBackgroundResult? result,
  })?
  _backgroundQuality;
  int _visibleMediaCount = 6;
  int _generation = 0;
  int _bindingGeneration = 0;
  bool _ownsRefresh = false, _bindingHold = false, _branchHold = false;
  String? _message, _sourceId, _invalidField;
  ({
    StorefrontMediaSource source,
    String requestId,
    String branchId,
    bool background,
    String? bannerField,
  })?
  _pendingPublish;
  ({
    StorefrontMediaSource source,
    String requestId,
    String branchId,
    String? backgroundMediaId,
    String? bannerMediaId,
    String? bannerField,
  })?
  _confirmedPublish;
  String c(String key) =>
      storefrontContentCopy(AppLocalizations.of(context), key);
  String _warningText(StorefrontContentWarning warning) =>
      '${c(warning.reason)} (${warning.field})';
  bool get _editable =>
      widget.enabled &&
      !_busy &&
      !_welcomeVideoBusy &&
      !_stale &&
      !_bindingHold &&
      _confirmedSave == null &&
      _confirmedPublish == null &&
      _pending == null &&
      _pendingPublish == null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _bindingGeneration++;
    _generation++;
    _headline.dispose();
    _selection.dispose();
    for (final controller in _appearanceColors.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StorefrontContentSection old) {
    super.didUpdateWidget(old);
    if (widget.topic != old.topic ||
        (_activeTab == 'websiteLogo' && widget.profileMediaEditor == null)) {
      _activeTab = _initialTab;
      if (!_stale && !_dirty && _message == 'saved') _message = null;
    }
    if (!identical(old.repository, widget.repository) ||
        !identical(old.catalog, widget.catalog) ||
        !identical(old.publisher, widget.publisher) ||
        !identical(old.backgroundPublisher, widget.backgroundPublisher) ||
        !identical(old.backgroundUpload, widget.backgroundUpload) ||
        old.savedBranchId != widget.savedBranchId) {
      final abandonedUpload = _uploadingBackground;
      final abandonedQuality = _preparingBackgroundQuality;
      final abandonedWelcomeVideo = _welcomeVideoBusy;
      _uploadingBackground = false;
      _welcomeVideoBusy = false;
      _welcomeVideos = null;
      _videoLoadGeneration++;
      _preparingBackgroundQuality = false;
      _backgroundQuality = null;
      _bindingGeneration++;
      _generation++;
      _ownsRefresh = false;
      _busy = false;
      // An in-flight or uncertain request remains owned by its original
      // transport. Never replay it on a replacement authenticated binding.
      _bindingHold =
          _bindingHold ||
          _pending != null ||
          _pendingPublish != null ||
          (old.savedBranchId != widget.savedBranchId &&
              (_confirmedSave != null || _confirmedPublish != null));
      _branchHold =
          _branchHold ||
          (old.savedBranchId != widget.savedBranchId && _bindingHold);
      if (_bindingHold || _confirmedSave != null || _confirmedPublish != null) {
        _stale = true;
        _message = _bindingHold ? 'bindingChanged' : 'savedReadFailed';
        final binding = _bindingGeneration;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && binding == _bindingGeneration)
            widget.onBusyChanged(true);
        });
      } else {
        _load();
        if (abandonedUpload || abandonedQuality || abandonedWelcomeVideo) {
          final binding = _bindingGeneration;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_current(binding)) widget.onBusyChanged(false);
          });
        }
      }
      return;
    }
    if (old.savedBranchId != widget.savedBranchId ||
        old.profileVersion != widget.profileVersion) {
      // This is our parent's acknowledgment, not a competing write. The
      // explicit refresh owns one child read using its returned version/branch.
      if (_ownsRefresh || _confirmedSave != null || _confirmedPublish != null)
        return;
      final snapshot = _read?.snapshot;
      if (!_stale &&
          snapshot?.branchId == widget.savedBranchId &&
          snapshot?.version == widget.profileVersion &&
          _media?.version == snapshot?.version)
        return;
      if (_dirty || _pending != null || _pendingPublish != null) {
        _stale = true;
        _message = 'conflict';
      } else if (!_busy) {
        _load();
      }
    }
  }

  void _notifyDraft(bool value) {
    if (_dirty == value) return;
    _dirty = value;
    if (mounted) widget.onDraftChanged(value);
  }

  void _setBusy(bool value) {
    if (!mounted) return;
    setState(() => _busy = value);
    widget.onBusyChanged(value);
  }

  Future<bool> _load({
    int? version,
    String? branchId,
    bool owned = false,
  }) async {
    if (!mounted) return false;
    final binding = _bindingGeneration;
    final repository = widget.repository;
    final catalog = widget.catalog;
    final expectedVersion = version ?? widget.profileVersion;
    final expectedBranch = branchId ?? widget.savedBranchId;
    bool propsMatch() =>
        owned ||
        (widget.profileVersion == expectedVersion &&
            widget.savedBranchId == expectedBranch);
    final generation = ++_generation;
    setState(() => _busy = true);
    final results = await Future.wait<Object?>(
      <Future<Object?> Function()>[
        () => repository.readContent(),
        () => repository.listContentMedia(),
      ].map(_safeRead),
    );
    if (!_current(binding) || generation != _generation) return false;
    final read = results[0] as StorefrontContentRead?;
    final media = results[1] as StorefrontContentMediaList?;
    final snapshot = read?.snapshot;
    // A failed/denied content read cannot enable this editor. Do not send an
    // unrelated menu/catalog read on that path; positive reads still require
    // all three acknowledgments while the same operation owns the lock.
    StorefrontContentCatalogData? choices;
    List<StorefrontWelcomeVideoMedia>? videos;
    if (propsMatch() &&
        read?.isOk == true &&
        snapshot != null &&
        media != null &&
        snapshot.branchId == expectedBranch &&
        snapshot.version == expectedVersion &&
        media.version == snapshot.version) {
      final related = await Future.wait<Object?>([
        _safeRead(
          () =>
              catalog?.loadContent(expectedBranch) ??
              Future<StorefrontContentCatalogData?>.value(),
        ),
        if (repository is StorefrontWelcomeVideoLibrary)
          _safeRead(
            () => (repository as StorefrontWelcomeVideoLibrary)
                .listWelcomeVideos(),
          ),
      ]);
      choices = related[0] as StorefrontContentCatalogData?;
      videos = related.length > 1
          ? related[1] as List<StorefrontWelcomeVideoMedia>?
          : null;
    }
    if (!_current(binding) || generation != _generation) return false;
    final verified =
        propsMatch() &&
        read?.isOk == true &&
        snapshot != null &&
        media != null &&
        choices != null &&
        snapshot.branchId == expectedBranch &&
        snapshot.version == expectedVersion &&
        media.version == snapshot.version;
    setState(() {
      if (!owned) _busy = false;
      if (!owned || verified) {
        _read =
            (!owned && read?.isOk == true && !verified ? null : read) ??
            const StorefrontContentRead(
              StorefrontContentReadStatus.unavailable,
            );
        _media = media;
        _welcomeVideos = videos;
        _catalog = choices;
      }
      _stale = !verified;
      if (!owned)
        _message = null; // The typed failure view owns its reload message.
      if (verified) {
        _draft = snapshot.document.editableCopy();
        final appearance = _draft!['appearance'] as Map?;
        for (final entry in _appearanceColors.entries) {
          entry.value.text = appearance?[entry.key] as String? ?? '';
        }
        _headline.text = _draft!['hero_headline'] as String? ?? '';
        _selection.text = _headline.text;
        _notifyDraft(false);
      }
    });
    return verified;
  }

  Future<void> _reloadWelcomeVideos() async {
    final binding = _bindingGeneration, generation = ++_videoLoadGeneration;
    final repository = widget.repository;
    if (repository is! StorefrontWelcomeVideoLibrary) return;
    final rows = await _safeRead(
      () => (repository as StorefrontWelcomeVideoLibrary).listWelcomeVideos(),
    );
    if (!_current(binding) || generation != _videoLoadGeneration) return;
    setState(() => _welcomeVideos = rows as List<StorefrontWelcomeVideoMedia>?);
  }

  Widget _welcomeVideoEditor() {
    final appearance = _draft?['appearance'] as Map?;
    final publisher = widget.publisher;
    final storage = publisher?.welcomeVideoStorage;
    final binding = _bindingGeneration;
    return StorefrontWelcomeVideoEditor(
      key: const Key('content-welcome-video'),
      media: _welcomeVideos ?? const [],
      libraryAvailable: _welcomeVideos != null,
      mode: appearance?['welcome_media_type'] as String?,
      selectedId: appearance?['welcome_video_media_id'] as String?,
      onChanged: _changeAppearance,
      onReload: _reloadWelcomeVideos,
      enabled: _editable,
      // Video publication refreshes only its library. It must not force an
      // unrelated text/mode draft to be saved before choosing a video.
      canPublish: _editable,
      bindingIdentity: '${widget.savedBranchId}|$_bindingGeneration',
      publisher: publisher == null
          ? null
          : StorefrontWelcomeVideoPublisher(
              invoker: publisher.welcomeVideoInvoker,
              organizationId: publisher.organizationId,
              restaurantId: publisher.restaurantId,
            ),
      uploader: storage == null || publisher == null
          ? null
          : StorefrontWelcomeVideoUpload(
              storage: storage,
              organizationId: publisher.organizationId,
              restaurantId: publisher.restaurantId,
            ),
      publicUrlFor: storage?.publicWelcomeVideoUrl,
      onBusyChanged: (busy) {
        if (!_current(binding)) return;
        setState(() => _welcomeVideoBusy = busy);
        widget.onBusyChanged(_busy || busy);
      },
    );
  }

  Future<Object?> _safeRead(Future<Object?> Function() action) async {
    try {
      return await action();
    } catch (_) {
      return null;
    }
  }

  bool _current(int binding) => mounted && binding == _bindingGeneration;

  Future<void> _refreshConfirmed(int binding) async {
    final refresh = widget.onRefresh;
    final published = _confirmedPublish != null;
    final backgroundMediaId = _confirmedPublish?.backgroundMediaId;
    final bannerMediaId = _confirmedPublish?.bannerMediaId;
    final selectedMediaId = backgroundMediaId ?? bannerMediaId;
    final publishedSource = _confirmedPublish?.source;
    _ownsRefresh = true;
    StorefrontContentRefresh parent;
    try {
      parent = await refresh();
    } catch (_) {
      parent = const StorefrontContentRefresh.unavailable();
    }
    if (!_current(binding)) return;
    final minimumVersion = _confirmedSave == null
        ? null
        : _confirmedSave!.expectedVersion + 1;
    final expectedBranch =
        _confirmedSave?.expectedBranchId ?? _confirmedPublish?.branchId;
    var verified =
        parent.isReady &&
        (expectedBranch == null || parent.branchId == expectedBranch) &&
        (minimumVersion == null || parent.version! >= minimumVersion);
    if (verified)
      verified = await _load(
        version: parent.version,
        branchId: parent.branchId,
        owned: true,
      );
    if (!_current(binding)) return;
    if (verified && selectedMediaId != null) {
      verified = _media!.rows.any(
        (row) =>
            row.media.id == selectedMediaId &&
            row.media.isLive &&
            row.media.variant == StorefrontVariant.w960 &&
            row.media.sourceBucket == publishedSource!.bucket &&
            row.media.sourceKey == publishedSource.key,
      );
    }
    _ownsRefresh = false;
    setState(() {
      _busy = false;
      _stale = !verified;
      if (verified) {
        if (selectedMediaId != null) {
          _draft!['appearance'] ??= <String, dynamic>{
            for (final key in storefrontAppearanceKeys) key: null,
          };
          _put(
            bannerMediaId != null
                ? 'appearance.${_confirmedPublish!.bannerField!}'
                : 'appearance.menu_background_media_id',
            selectedMediaId,
          );
          if (bannerMediaId != null &&
              _confirmedPublish!.bannerField == 'menu_banner_media_id')
            _put('appearance.menu_banner_enabled', true);
          _notifyDraft(true);
          // Refresh happened before this unsaved selection. Rebuild the picker
          // with its new initial value without changing any saved profile slot.
          _generation++;
        }
        _confirmedSave = null;
        _confirmedPublish = null;
        _message = backgroundMediaId != null
            ? 'menuBackgroundSelected'
            : published
            ? 'published'
            : 'saved';
      } else {
        _message = published ? 'publishedReadFailed' : 'savedReadFailed';
      }
    });
    widget.onBusyChanged(!verified);
  }

  Future<void> _resumeConfirmedRead() async {
    if (!mounted ||
        _busy ||
        _bindingHold ||
        (_confirmedSave == null && _confirmedPublish == null))
      return;
    final binding = _bindingGeneration;
    _setBusy(true);
    await _refreshConfirmed(binding);
  }

  Future<void> _reload() async {
    if (!mounted ||
        _busy ||
        _welcomeVideoBusy ||
        _pending != null ||
        _pendingPublish != null ||
        _confirmedSave != null ||
        _confirmedPublish != null)
      return;
    final binding = _bindingGeneration;
    if (_dirty && !await _confirm('discard')) return;
    if (!_current(binding) || _busy || _welcomeVideoBusy) return;
    _notifyDraft(false);
    _setBusy(true);
    _ownsRefresh = true;
    StorefrontContentRefresh parent;
    try {
      parent = await widget.onRefresh();
    } catch (_) {
      parent = const StorefrontContentRefresh.unavailable();
    }
    if (!_current(binding)) return;
    var verified = parent.isReady;
    if (verified)
      verified = await _load(
        version: parent.version,
        branchId: parent.branchId,
        owned: true,
      );
    if (!_current(binding)) return;
    _ownsRefresh = false;
    setState(() {
      _busy = false;
      _stale = !verified;
      _message = verified ? null : 'loadFailed';
    });
    widget.onBusyChanged(!verified);
  }

  Object? _get(String path) {
    Object? value = _draft;
    for (final p in path.split('.')) {
      value = value is List ? value[int.parse(p)] : (value as Map)[p];
    }
    return value;
  }

  void _put(String path, Object? value) {
    Object? parent = _draft;
    final keys = path.split('.');
    for (final p in keys.take(keys.length - 1)) {
      parent = parent is List ? parent[int.parse(p)] : (parent as Map)[p];
    }
    if (parent is List) {
      parent[int.parse(keys.last)] = value;
    } else {
      (parent as Map)[keys.last] = value;
    }
  }

  void _change(String path, Object? value) {
    if (!mounted || !_editable) return;
    setState(() {
      _put(path, value);
      _notifyDraft(true);
      _message = null;
      _invalidField = null;
    });
  }

  Widget _text(String path, String label, {int lines = 1}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: TextFormField(
      key: ValueKey('content-$path-$_generation'),
      initialValue: _get(path) as String? ?? '',
      enabled: _editable,
      decoration: InputDecoration(labelText: c(label)),
      maxLines: lines,
      onChanged: (text) => _change(path, text),
    ),
  );

  Widget _appearanceColor(String field, String label) {
    final appearance = _draft?['appearance'] as Map?;
    final value = appearance?[field] as String? ?? '';
    final controller = _appearanceColors.putIfAbsent(
      field,
      () => TextEditingController(text: value),
    );
    final valid =
        value.isEmpty ||
        (value.length == 7 && storefrontAppearanceHex.hasMatch(value));
    final binding = _bindingGeneration;
    final generation = _generation;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: StorefrontColorControl(
        key: ValueKey('content-appearance.$field-control-$_generation'),
        id: 'content-appearance.$field',
        label: c(label),
        value: value.isEmpty ? null : value,
        role: field == 'text_color'
            ? StorefrontColorRole.text
            : StorefrontColorRole.buttonText,
        sample: StorefrontColorSample(
          background: widget.colorSample.background,
          accent: widget.colorSample.accent,
          text: appearance?['text_color'] as String?,
          buttonText: appearance?['button_text_color'] as String?,
        ),
        enabled: _editable,
        onChanged: (hex) {
          if (_current(binding) && generation == _generation) {
            _changeAppearance(field, hex);
          }
        },
        advancedField: TextFormField(
          key: ValueKey('content-appearance.$field-$_generation'),
          controller: controller,
          enabled: _editable,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: c(label),
            helperText: c('appearanceHexHelp'),
            errorText: valid ? null : c('appearanceHexInvalid'),
            prefixIcon: value.isNotEmpty && valid
                ? Icon(
                    Icons.circle,
                    color: Color(
                      int.parse('ff${value.substring(1)}', radix: 16),
                    ),
                  )
                : const Icon(Icons.palette_outlined),
          ),
          onChanged: (text) =>
              _changeAppearance(field, text.isEmpty ? null : text),
        ),
      ),
    );
  }

  Widget _siteTheme() {
    final appearance = _draft?['appearance'] as Map?;
    final selected = appearance?['site_theme'] as String?;
    final mediaId = appearance?['menu_background_media_id'] as String?;
    final rows = (_media?.rows ?? <StorefrontContentMediaRow>[]).where(
      (row) => row.media.isLive,
    );
    final image =
        rows.where((row) => row.media.id == mediaId).firstOrNull ??
        rows
            .where((row) => row.media.inUse.contains(StorefrontSlot.hero))
            .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: DropdownButtonFormField<String>(
            key: ValueKey('content-appearance.site_theme-$_generation'),
            initialValue: selected ?? '',
            isExpanded: true,
            decoration: InputDecoration(labelText: c('siteTheme')),
            items: [
              DropdownMenuItem(value: '', child: Text(c('siteThemeLegacy'))),
              DropdownMenuItem(
                value: 'light',
                child: Text(c('siteThemeLight')),
              ),
              DropdownMenuItem(value: 'dark', child: Text(c('siteThemeDark'))),
            ],
            onChanged: _editable
                ? (value) {
                    final next = value == '' ? null : value;
                    if (next != selected) _changeAppearance('site_theme', next);
                  }
                : null,
          ),
        ),
        Text(c('siteThemeHelp')),
        if (selected != null) ...[
          const SizedBox(height: 12),
          StorefrontSiteThemePreview(
            siteTheme: selected,
            scenePreset: appearance?['scene_preset'] as String?,
            sample: StorefrontColorSample(
              background: widget.colorSample.background,
              accent: widget.colorSample.accent,
              text: appearance?['text_color'] as String?,
              buttonText: appearance?['button_text_color'] as String?,
            ),
            backgroundUrl: image == null
                ? null
                : widget.publicUrlFor?.call(image.media.objectKey),
            dim: appearance?['menu_background_dim'] as int? ?? 15,
          ),
          Text(
            c('siteThemeRetained'),
            key: const Key('content-site-theme-retained'),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _appearanceFont() {
    final appearance = _draft?['appearance'] as Map?;
    final font = appearance?['font_family'] as String?;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DropdownButtonFormField<String>(
        key: ValueKey('content-appearance.font_family-$_generation'),
        initialValue: font ?? '',
        isExpanded: true,
        decoration: InputDecoration(labelText: c('appearanceFont')),
        items: [
          DropdownMenuItem(value: '', child: Text(c('appearanceFontDefault'))),
          for (final value in storefrontFontFamilies)
            DropdownMenuItem(value: value, child: Text(c('font_$value'))),
        ],
        onChanged: _editable
            ? (value) =>
                  _changeAppearance('font_family', value == '' ? null : value)
            : null,
      ),
    );
  }

  void _changeAppearance(String field, Object? value) {
    if (!mounted || !_editable) return;
    if (field == 'menu_background_media_id') _backgroundQuality = null;
    final controller = _appearanceColors[field];
    if (controller != null && controller.text != (value ?? '')) {
      controller.text = value as String? ?? '';
    }
    _draft!['appearance'] ??= <String, dynamic>{
      for (final key in storefrontAppearanceKeys) key: null,
    };
    _change('appearance.$field', value);
  }

  Widget _menuBackground() {
    final appearance = _draft?['appearance'] as Map?;
    final mediaId = appearance?['menu_background_media_id'] as String?;
    final dim = appearance?['menu_background_dim'] as int?;
    final light = appearance?['site_theme'] == 'light';
    final media = (_media?.rows ?? <StorefrontContentMediaRow>[])
        .where((row) => row.media.id == mediaId && row.media.isLive)
        .firstOrNull;
    final referenceFallback =
        appearance?['scene_preset'] == 'reference_dark' &&
        (_media?.rows.any(
              (row) =>
                  row.media.isLive &&
                  row.media.inUse.contains(StorefrontSlot.hero),
            ) ??
            false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('menu_background'),
        Text(c('menuBackgroundHelp')),
        if (widget.backgroundUpload?.supported == true &&
            widget.publisher != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('content-menu-background-upload'),
              onPressed: _editable && !_dirty ? _uploadMenuBackground : null,
              icon: const Icon(Icons.upload_outlined),
              label: Text(c('menuBackgroundUpload')),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: DropdownButtonFormField<String>(
            key: ValueKey(
              'content-appearance.menu_background_media_id-$_generation',
            ),
            initialValue: mediaId == null
                ? ''
                : (media != null ? mediaId : null),
            isExpanded: true,
            decoration: InputDecoration(labelText: c('menuBackgroundImage')),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(c('menuBackgroundInherit')),
              ),
              ..._mediaOptions(),
            ],
            onChanged: _editable
                ? (value) => _changeAppearance(
                    'menu_background_media_id',
                    value == '' ? null : value,
                  )
                : null,
          ),
        ),
        if (media != null) ...[
          if (widget.publicUrlFor != null)
            Builder(
              builder: (context) => TickerMode.valuesOf(context).enabled
                  ? Image.network(
                      widget.publicUrlFor!(media.media.objectKey).toString(),
                      height: 100,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  : const SizedBox.shrink(),
            ),
          Text(_mediaDimensions(media.media)),
          Text(c('backgroundResolutionHelp')),
          if (widget.backgroundPublisher != null) ...[
            if (_backgroundQuality?.mediaId == mediaId)
              Semantics(
                liveRegion: true,
                child: Text(
                  _backgroundQualityText(),
                  key: const Key('content-background-quality-status'),
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('content-background-quality-prepare'),
                onPressed:
                    _editable &&
                        !_dirty &&
                        !(_backgroundQuality?.mediaId == mediaId &&
                            [
                              StorefrontBackgroundStatus.published,
                              StorefrontBackgroundStatus.notNeeded,
                            ].contains(_backgroundQuality?.result?.status))
                    ? () => _prepareExistingBackground(media.media)
                    : null,
                icon: const Icon(Icons.high_quality_outlined),
                label: Text(
                  c(
                    _backgroundQuality?.mediaId == mediaId &&
                            _backgroundQuality?.result?.status ==
                                StorefrontBackgroundStatus.uncertain
                        ? 'backgroundQualityRetry'
                        : 'backgroundQualityPrepare',
                  ),
                ),
              ),
            ),
          ],
        ],
        Text(c('menuBackgroundDim').replaceAll('{percent}', '${dim ?? 15}')),
        Slider(
          key: const Key('content-appearance.menu_background_dim'),
          value: (dim ?? 15).toDouble(),
          min: 0,
          max: 80,
          divisions: 80,
          label: '${dim ?? 15}%',
          onChanged: _editable && !light && (media != null || referenceFallback)
              ? (value) =>
                    _changeAppearance('menu_background_dim', value.round())
              : null,
        ),
        Text(c(light ? 'menuBackgroundDimLight' : 'menuBackgroundDimHelp')),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('content-menu-background-dim-reset'),
            onPressed: _editable && !light && dim != null
                ? () => _changeAppearance('menu_background_dim', null)
                : null,
            child: Text(c('menuBackgroundDimDefault')),
          ),
        ),
      ],
    );
  }

  Widget _scenePreset() {
    final appearance = _draft?['appearance'] as Map?;
    final current = appearance?['scene_preset'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('sceneTitle'),
        Text(
          c(current == 'reference_dark' ? 'sceneReference' : 'sceneLegacy'),
          key: const Key('content-scene-selection'),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const Key('content-scene-preview'),
            onPressed: _editable ? _previewScene : null,
            icon: const Icon(Icons.compare_outlined),
            label: Text(c('sceneOpen')),
          ),
        ),
      ],
    );
  }

  Future<void> _previewScene() async {
    if (!_editable) return;
    final binding = _bindingGeneration, generation = _generation;
    final appearance = _draft?['appearance'] as Map?;
    final current = appearance?['scene_preset'] as String?;
    final mediaId = appearance?['menu_background_media_id'] as String?;
    final rows = (_media?.rows ?? <StorefrontContentMediaRow>[]).where(
      (row) => row.media.isLive,
    );
    final custom = rows.where((row) => row.media.id == mediaId).firstOrNull;
    final image =
        custom ??
        rows
            .where((row) => row.media.inUse.contains(StorefrontSlot.hero))
            .firstOrNull;
    final result = await showDialog<StorefrontSceneChoice>(
      context: context,
      builder: (_) => StorefrontScenePresetDialog(
        currentPreset: current,
        sample: StorefrontColorSample(
          background: widget.colorSample.background,
          accent: widget.colorSample.accent,
          text: appearance?['text_color'] as String?,
          buttonText: appearance?['button_text_color'] as String?,
        ),
        backgroundUrl: image == null
            ? null
            : widget.publicUrlFor?.call(image.media.objectKey),
        customBackground: custom != null,
        dim: appearance?['menu_background_dim'] as int? ?? 15,
        headline: _headline.text,
      ),
    );
    if (result == null ||
        !_current(binding) ||
        generation != _generation ||
        !_editable ||
        current == result.preset)
      return;
    _changeAppearance('scene_preset', result.preset);
  }

  Widget _select(
    String path,
    String label,
    List<DropdownMenuItem<String>> choices, {
    bool nullable = true,
    String nullLabel = 'none',
  }) {
    final value = _get(path) as String?;
    final items = <DropdownMenuItem<String>>[
      if (nullable) DropdownMenuItem(value: '', child: Text(c(nullLabel))),
      ...choices,
    ];
    final valid = items.any((item) => item.value == (value ?? ''));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DropdownButtonFormField<String>(
        key: ValueKey('content-select-$path-$_generation'),
        initialValue: valid ? (value ?? '') : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: c(label)),
        items: items,
        onChanged: _editable
            ? (value) => _change(path, value == '' ? null : value)
            : null,
      ),
    );
  }

  List<DropdownMenuItem<String>> _options(
    List<StorefrontContentChoice> choices,
  ) => [
    for (final option in choices)
      DropdownMenuItem(
        value: option.id,
        child: Text(option.name, overflow: TextOverflow.ellipsis),
      ),
  ];
  List<DropdownMenuItem<String>> _enum(List<String> values) => [
    for (final value in values)
      DropdownMenuItem(value: value, child: Text(c(value))),
  ];
  Widget _title(String key) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(c(key), style: Theme.of(context).textTheme.titleSmall),
  );
  Future<bool> _confirm(String title, {String? text}) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(c(title)),
          content: text == null ? null : SelectableText(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(c('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(c('confirm')),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> _normalizeHeadline() async {
    if (!mounted || !_editable) return;
    final binding = _bindingGeneration;
    final original = _headline.text;
    try {
      final normalized = unicode.normalizeContentText(
        original,
        120,
        legacy: true,
      );
      if (normalized == null) {
        setState(() => _message = 'invalid');
        return;
      }
      if (normalized != original &&
          !await _confirm('normalize', text: normalized))
        return;
      if (!_current(binding) || !_editable || _headline.text != original)
        return;
      setState(() {
        _headline.text = normalized;
        _selection.text = normalized;
        _put('hero_headline', normalized);
        _put('hero.format', null);
        _notifyDraft(true);
      });
    } on FormatException {
      if (_current(binding)) setState(() => _message = 'invalid');
    }
  }

  void _format({required bool highlight}) {
    if (!mounted || !_editable) return;
    final text = _selection.text;
    if (text.isEmpty || text != _headline.text) {
      setState(() => _message = 'invalid');
      return;
    }
    final selection = _selection.selection;
    final range = unicode.utf16SelectionToCodepoints(
      text,
      selection.baseOffset,
      selection.extentOffset,
    );
    if (range == null) {
      setState(() => _message = 'invalid');
      return;
    }
    final old = _get('hero.format') as Map?;
    final start = highlight
        ? range[0]
        : (old?['highlight'] as Map?)?['start'] as int?;
    final end = highlight
        ? range[1]
        : (old?['highlight'] as Map?)?['end'] as int?;
    final b = highlight ? (old?['break_before'] as int?) : range[0];
    if (!unicode.heroFormatValid(text, start, end, b)) {
      setState(() => _message = 'invalid');
      return;
    }
    _change('hero.format', {
      'text': text,
      'highlight': start == null ? null : {'start': start, 'end': end},
      'break_before': b,
    });
  }

  Widget _formatEditor() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _title('format'),
      Text(c('formatHelp')),
      TextButton(
        onPressed: _editable ? _normalizeHeadline : null,
        child: Text(c('normalize')),
      ),
      TextField(
        key: const Key('content-headline-selection'),
        controller: _selection,
        readOnly: true,
        enableInteractiveSelection: true,
        maxLines: null,
        decoration: InputDecoration(labelText: c('format')),
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            key: const Key('content-highlight'),
            onPressed: _editable ? () => _format(highlight: true) : null,
            child: Text(c('highlight')),
          ),
          TextButton(
            key: const Key('content-break'),
            onPressed: _editable ? () => _format(highlight: false) : null,
            child: Text(c('break')),
          ),
          TextButton(
            onPressed: _editable ? () => _change('hero.format', null) : null,
            child: Text(c('clearFormat')),
          ),
        ],
      ),
      if (_get('hero.format') case final Map format)
        Text(
          '${format['highlight'] ?? ''} ${format['break_before'] ?? ''}',
          key: const Key('content-format-offsets'),
        ),
    ],
  );
  // Segments take precedence on the public menu. Keep the single text in the
  // document, so removing the last segment restores it without a migration.
  Widget _announcement() {
    const path = 'announcement_segments';
    final segmented = (_get(path) as List?)?.isNotEmpty ?? false;
    return Column(
      key: const Key('content-announcement'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (segmented) ...[
          _stringList(path, 'segments', 6),
          Text(c('segmentsHelp')),
        ] else ...[
          _text('announcement_text', 'announcement', lines: 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('content-use-segments'),
              onPressed: _editable ? () => _change(path, ['']) : null,
              icon: const Icon(Icons.view_week_outlined),
              label: Text(c('useSegments')),
            ),
          ),
        ],
      ],
    );
  }

  Widget _stringList(String path, String label, int max) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _title(label),
      for (var i = 0; i < ((_get(path) as List?)?.length ?? 0); i++)
        Row(
          children: [
            Expanded(child: _text('$path.$i', label)),
            IconButton(
              tooltip: c('remove'),
              onPressed: _editable
                  ? () {
                      setState(() {
                        (_get(path) as List).removeAt(i);
                        _generation++;
                        _notifyDraft(true);
                      });
                    }
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ],
        ),
      TextButton.icon(
        onPressed: _editable && ((_get(path) as List?)?.length ?? 0) < max
            ? () {
                setState(() {
                  final list = List<dynamic>.from((_get(path) as List?) ?? []);
                  list.add('');
                  _put(path, list);
                  _generation++;
                  _notifyDraft(true);
                });
              }
            : null,
        icon: const Icon(Icons.add),
        label: Text(c('add')),
      ),
    ],
  );
  List<DropdownMenuItem<String>> _mediaOptions() => [
    for (final row in _media?.rows ?? <StorefrontContentMediaRow>[])
      if (row.media.isLive)
        DropdownMenuItem(
          value: row.media.id,
          child: Text(
            '${dashboardCount(row.media.width)}×${dashboardCount(row.media.height)} · ${row.media.id.substring(0, 8)}',
          ),
        ),
  ];
  Widget _mediaPicker(String path) => _select(path, 'media', _mediaOptions());
  Widget _module(String kind) {
    final value = _get(kind) as Map?;
    final promo = kind == 'promo';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(kind),
        SwitchListTile(
          title: Text(c('enabled')),
          value: value != null,
          onChanged: _editable
              ? (enabled) {
                  _change(
                    kind,
                    enabled
                        ? {
                            'kicker': '',
                            'title': '',
                            'body': '',
                            if (promo)
                              'target': {
                                'kind': 'category',
                                'category_id': null,
                              },
                            'editorial_media_id': null,
                            if (!promo) 'facts': <Object?>[],
                          }
                        : null,
                  );
                  _generation++;
                }
              : null,
        ),
        if (value != null) ...[
          if (promo) ...[
            DropdownButtonFormField<String>(
              key: ValueKey('content-promo-kind-$_generation'),
              isExpanded: true,
              initialValue: (value['target'] as Map)['kind'] as String,
              items: _enum(['category', 'item']),
              onChanged: _editable
                  ? (kind) {
                      setState(() {
                        value['target'] = {
                          'kind': kind,
                          kind == 'category' ? 'category_id' : 'item_id': null,
                        };
                        if (kind == 'category') {
                          value['editorial_media_id'] = null;
                        } else {
                          value.remove('editorial_media_id');
                        }
                        _generation++;
                        _notifyDraft(true);
                      });
                    }
                  : null,
            ),
            if ((value['target'] as Map)['kind'] == 'category')
              _select(
                'promo.target.category_id',
                'category',
                _options(
                  (_catalog?.categories ?? [])
                      .where((x) => x.available)
                      .toList(),
                ),
              )
            else ...[
              _select(
                'promo.target.item_id',
                'item',
                _options(
                  (_catalog?.items ?? [])
                      .where((x) => x.available && x.hasSourceImage)
                      .toList(),
                ),
              ),
              Text(c('promoItemCandidates')),
            ],
          ],
          _text('$kind.kicker', 'kicker'),
          _text('$kind.title', 'moduleTitle'),
          _text('$kind.body', 'body', lines: 3),
          if (!promo || (value['target'] as Map)['kind'] == 'category')
            _mediaPicker('$kind.editorial_media_id'),
          if (!promo) _stringList('story.facts', 'facts', 3),
        ],
      ],
    );
  }

  Widget _presentations(bool categories) {
    final path = categories ? 'category_presentation' : 'item_presentation';
    final idKey = categories ? 'category_id' : 'item_id';
    final rows = _get(path) as List;
    final choices = categories ? _catalog?.categories : _catalog?.items;
    final selected = rows.map((r) => (r as Map)[idKey]).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(categories ? 'categoryPresentation' : 'itemPresentation'),
        for (var i = 0; i < rows.length; i++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          choices
                                  ?.where(
                                    (choice) =>
                                        choice.id == (rows[i] as Map)[idKey],
                                  )
                                  .firstOrNull
                                  ?.name ??
                              c('relation_unavailable'),
                        ),
                      ),
                      IconButton(
                        tooltip: c('remove'),
                        onPressed: _editable
                            ? () {
                                setState(() {
                                  rows.removeAt(i);
                                  _generation++;
                                  _notifyDraft(true);
                                });
                              }
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                    ],
                  ),
                  if (categories) ...[
                    _text('$path.$i.heading', 'heading'),
                    _text('$path.$i.blurb', 'blurb'),
                    // The menu only uses text for category headers. Leave
                    // any saved editorial_media_id intact in the row.
                  ],
                  _select(
                    '$path.$i.image_fit',
                    'fit',
                    _enum(['fill', 'whole-image']),
                    nullLabel: 'inherit',
                  ),
                  _select(
                    '$path.$i.card_layout',
                    'layout',
                    _enum(['standard', 'cutout']),
                    nullLabel: 'inherit',
                  ),
                ],
              ),
            ),
          ),
        DropdownButtonFormField<String>(
          key: ValueKey('content-add-$path-$_generation'),
          isExpanded: true,
          initialValue: null,
          decoration: InputDecoration(labelText: c('add')),
          items: _options(
            (choices ?? [])
                .where((choice) => !selected.contains(choice.id))
                .toList(),
          ),
          onChanged: _editable && rows.length < (categories ? 100 : 500)
              ? (id) {
                  if (id == null) return;
                  setState(() {
                    rows.add({
                      idKey: id,
                      'image_fit': null,
                      'card_layout': null,
                      if (categories) ...{
                        'heading': null,
                        'blurb': null,
                        'editorial_media_id': null,
                      },
                    });
                    _generation++;
                    _notifyDraft(true);
                  });
                }
              : null,
        ),
      ],
    );
  }

  Map<String, dynamic> _normalizedDraft() {
    final json = jsonDecode(jsonEncode(_draft)) as Map<String, dynamic>;
    void norm(Map map, String key, int max, {bool legacy = false}) {
      map[key] = unicode.normalizeContentText(
        map[key] as String?,
        max,
        legacy: legacy,
      );
    }

    for (final (field, max) in [
      ('hero_headline', 120),
      ('hero_subline', 180),
      ('announcement_text', 240),
    ]) {
      norm(json, field, max, legacy: true);
    }
    final hero = json['hero'] as Map;
    for (final (field, max) in [
      ('eyebrow', 60),
      ('stamp', 80),
      ('footnote', 120),
    ]) {
      norm(hero, field, max);
    }
    final segments = json['announcement_segments'] as List?;
    if (segments != null) {
      json['announcement_segments'] = segments.isEmpty
          ? null
          : [
              for (final s in segments)
                unicode.normalizeContentText(s as String?, 40),
            ];
    }
    for (final kind in ['promo', 'story']) {
      final module = json[kind] as Map?;
      if (module == null) continue;
      for (final (field, max) in [
        ('kicker', 60),
        ('title', 120),
        ('body', 600),
      ]) {
        norm(module, field, max);
      }
      if (kind == 'story') {
        module['facts'] = [
          for (final fact in module['facts'] as List)
            unicode.normalizeContentText(fact as String?, 80),
        ];
      }
    }
    for (final row in json['category_presentation'] as List) {
      norm(row as Map, 'heading', 80);
      norm(row, 'blurb', 120);
    }
    return json;
  }

  Future<void> _save({bool replay = false}) async {
    if (!mounted ||
        _busy ||
        (!replay && !_editable) ||
        _bindingHold ||
        (replay && _pending == null))
      return;
    final binding = _bindingGeneration;
    final repository = widget.repository;
    final snapshot = _read?.snapshot;
    if (snapshot == null) return;
    StorefrontContentAttempt attempt;
    try {
      attempt = replay
          ? _pending!
          : repository.prepareContent(
              expectedVersion: snapshot.version,
              expectedBranchId: snapshot.branchId,
              document: StorefrontContentDocument.fromJson(_normalizedDraft()),
            );
    } on StorefrontDecodeException catch (error) {
      setState(() {
        _message = 'invalid';
        _invalidField = _fieldLabel(error.field);
      });
      return;
    } catch (_) {
      setState(() => _message = 'invalid');
      return;
    }
    // Until a definitive response arrives, retain the exact original attempt.
    _pending = attempt;
    _setBusy(true);
    StorefrontContentWrite result;
    try {
      result = await repository.saveContent(attempt);
    } catch (_) {
      result = StorefrontContentWrite(
        StorefrontContentWriteStatus.uncertain,
        attempt: attempt,
      );
    }
    if (!_current(binding)) return;
    switch (result.status) {
      case StorefrontContentWriteStatus.ok:
        _pending = null;
        _confirmedSave = attempt;
        _notifyDraft(false);
        await _refreshConfirmed(binding);
        return;
      case StorefrontContentWriteStatus.uncertain:
        setState(() {
          _pending = attempt;
          _busy = false;
          _message = 'uncertain';
        });
        widget.onBusyChanged(true);
        return;
      case StorefrontContentWriteStatus.conflict:
      case StorefrontContentWriteStatus.branchConflict:
        setState(() {
          _pending = null;
          _stale = true;
          _message = 'conflict';
        });
      case StorefrontContentWriteStatus.denied:
        setState(() => _message = 'denied');
      case StorefrontContentWriteStatus.notFound:
        setState(() => _message = 'missing');
      case StorefrontContentWriteStatus.invalid:
        setState(() {
          _message = result.reason == 'target_invalid'
              ? 'targetInvalid'
              : 'invalid';
          _invalidField = _fieldLabel(result.field);
        });
      case StorefrontContentWriteStatus.unavailable:
        setState(() => _message = 'unavailable');
    }
    _pending = null;
    _setBusy(false);
  }

  Future<bool> _prepareWelcomeImageSave() async {
    if (!_editable) return false;
    if (!_dirty) return true;
    final binding = _bindingGeneration;
    final snapshot = _read?.snapshot;
    if (snapshot == null) return false;
    await _save();
    return _current(binding) &&
        _editable &&
        !_dirty &&
        _message == 'saved' &&
        _read?.snapshot?.branchId == snapshot.branchId &&
        _read?.snapshot?.version == snapshot.version + 1;
  }

  String? _fieldLabel(String? field) => switch (field?.split('.').first) {
    'hero_headline' => 'headline',
    'hero_subline' => 'subline',
    'announcement_text' => 'announcement',
    'announcement_segments' => 'segments',
    'hero' => 'hero',
    'promo' => 'promo',
    'story' => 'story',
    'category_presentation' => 'categoryPresentation',
    'item_presentation' => 'itemPresentation',
    'appearance' => 'appearance',
    _ => null,
  };

  List<({String id, String label, StorefrontMediaSource source})> _sources(
    StorefrontSourceOptions? sources,
  ) => [
    if (sources?.receiptLogoKey case final String key)
      (
        id: 'logo',
        label: c('editorial'),
        source: StorefrontMediaSource.receiptLogo(key),
      ),
    for (final image in sources?.menuImages ?? <StorefrontMenuImageOption>[])
      (
        id: image.itemId,
        label: image.itemName,
        source: StorefrontMediaSource.menuImage(image.imageKey),
      ),
  ];
  String _backgroundQualityText() {
    final result = _backgroundQuality?.result;
    if (result == null) return c('backgroundQualityWorking');
    return switch (result.status) {
      StorefrontBackgroundStatus.published => dashboardCountsLabel(
        c('backgroundQualityReady')
            .replaceAll(
              '{size}',
              '\u2066${result.width}×${result.height}\u2069',
            )
            .replaceAll('{bytes}', '${result.byteLength}'),
      ),
      StorefrontBackgroundStatus.notNeeded => c('backgroundQualityNative'),
      StorefrontBackgroundStatus.uncertain => c('backgroundQualityUncertain'),
      _ => c('backgroundQualityUnavailable'),
    };
  }

  Future<void> _prepareExistingBackground(StorefrontMediaRow media) async {
    if (!_editable || _dirty || widget.backgroundPublisher == null) return;
    final binding = _bindingGeneration;
    _preparingBackgroundQuality = true;
    _setBusy(true);
    await _prepareBackgroundQuality(
      mediaId: media.id,
      width: media.width,
      height: media.height,
    );
    if (_current(binding)) {
      _preparingBackgroundQuality = false;
      _setBusy(false);
    }
  }

  Future<void> _prepareBackgroundQuality({
    required String mediaId,
    required int width,
    required int height,
    int? baseRung,
  }) async {
    final publisher = widget.backgroundPublisher;
    if (publisher == null) return;
    final binding = _bindingGeneration;
    final previous = _backgroundQuality;
    final retry =
        previous?.mediaId == mediaId &&
        previous?.result?.status == StorefrontBackgroundStatus.uncertain;
    final requestId = retry
        ? previous!.requestId
        : storefrontRequestId('pbl:background:hd:', [
            widget.savedBranchId,
            mediaId,
          ], DateTime.now().microsecondsSinceEpoch);
    final proofRung = baseRung ?? (retry ? previous?.baseRung : null);
    setState(
      () => _backgroundQuality = (
        mediaId: mediaId,
        requestId: requestId,
        baseRung: proofRung,
        cursor: retry ? previous?.cursor : null,
        result: null,
      ),
    );
    StorefrontBackgroundResult result;
    try {
      result = await publisher.publish(
        requestId: requestId,
        branchId: widget.savedBranchId,
        baseMediaId: mediaId,
        baseWidth: width,
        baseHeight: height,
        baseRung: proofRung,
        cursor: retry ? previous?.cursor : null,
        isCurrent: () => _current(binding),
      );
    } catch (_) {
      result = const StorefrontBackgroundResult(
        StorefrontBackgroundStatus.uncertain,
      );
    }
    if (!_current(binding)) return;
    setState(
      () => _backgroundQuality = (
        mediaId: mediaId,
        requestId: requestId,
        baseRung: result.baseRung ?? proofRung,
        cursor: result.cursor,
        result: result,
      ),
    );
    // Optional companion publication never selects, saves, or re-points an
    // image. The existing base and whole-document CAS remain usable.
  }

  Future<void> _uploadMenuBackground({
    bool banner = false,
    bool desktop = false,
  }) async {
    final upload = widget.backgroundUpload;
    if (!_editable || _dirty || upload == null || widget.publisher == null)
      return;
    final binding = _bindingGeneration;
    _uploadingBackground = true;
    _setBusy(true);
    StorefrontMediaSource? source;
    try {
      source = await upload.pickAndUpload(isCurrent: () => _current(binding));
    } catch (_) {
      if (_current(binding))
        setState(() => _message = 'menuBackgroundUploadFailed');
    }
    if (!_current(binding)) return;
    _uploadingBackground = false;
    _setBusy(false);
    if (source != null)
      await _publish(
        uploadedBackground: source,
        bannerUpload: banner,
        desktopBannerUpload: desktop,
      );
  }

  Future<void> _publish({
    bool replay = false,
    StorefrontMediaSource? uploadedBackground,
    bool bannerUpload = false,
    bool desktopBannerUpload = false,
  }) async {
    if (!mounted ||
        _busy ||
        (!replay && (!_editable || _dirty)) ||
        _bindingHold ||
        (replay && _pendingPublish == null))
      return;
    final binding = _bindingGeneration;
    final publisher = widget.publisher;
    final reloadSources = widget.reloadSources;
    final branch = widget.savedBranchId;
    final background =
        uploadedBackground != null || (replay && _pendingPublish!.background);
    // The exact destination survives a delayed response or explicit replay.
    // Publishing a desktop asset must never overwrite the phone selection.
    final bannerField = replay
        ? _pendingPublish!.bannerField
        : desktopBannerUpload
        ? 'menu_banner_desktop_media_id'
        : bannerUpload
        ? 'menu_banner_media_id'
        : null;
    final banner = bannerField != null;
    if (publisher == null) return;
    final initial = _sources(
      widget.sources,
    ).where((source) => source.id == _sourceId).firstOrNull;
    if (!replay && !background && initial == null) return;
    if (!replay && !background && !await _confirm('publishConfirm')) return;
    if (!_current(binding)) return;
    if (!replay && (!_editable || _dirty)) return;
    _setBusy(true);
    final source =
        _pendingPublish?.source ?? uploadedBackground ?? initial!.source;
    StorefrontSourceOptions? fresh;
    if (!background) {
      try {
        fresh = await reloadSources?.call();
      } catch (_) {
        fresh = null;
      }
    }
    if (!_current(binding)) return;
    if (!replay &&
        !background &&
        (fresh == null ||
            !_sources(fresh).any(
              (entry) =>
                  entry.source.bucket == source.bucket &&
                  entry.source.key == source.key,
            ))) {
      _setBusy(false);
      setState(() => _message = 'mediaUnavailable');
      return;
    }
    final requestId =
        _pendingPublish?.requestId ??
        storefrontRequestId('pbl:storefront:editorial:', [
          branch,
          source.bucket.wire,
          source.key,
        ], DateTime.now().microsecondsSinceEpoch);
    StorefrontPublishResult result;
    _pendingPublish = (
      source: source,
      requestId: requestId,
      branchId: branch,
      background: background,
      bannerField: bannerField,
    );
    try {
      result = await publisher.publish(
        slot: StorefrontEditorialTarget.editorial,
        source: source,
        requestId: requestId,
      );
    } catch (_) {
      result = StorefrontPublishResult(
        StorefrontPublishStatus.uncertain,
        requestId: requestId,
        slot: StorefrontEditorialTarget.editorial,
      );
    }
    if (!_current(binding)) return;
    if (result.isPublished &&
        background &&
        (result.media == null ||
            result.media!.variant != StorefrontVariant.w960 ||
            result.media!.sourceBucket != source.bucket ||
            result.media!.sourceKey != source.key)) {
      _pendingPublish = null;
      setState(() => _message = 'mediaUnavailable');
      _setBusy(false);
      return;
    }
    if (result.isPublished) {
      if (background &&
          (!banner || bannerField == 'menu_banner_desktop_media_id') &&
          widget.backgroundPublisher != null) {
        final media = result.media!;
        await _prepareBackgroundQuality(
          mediaId: media.id,
          width: media.width,
          height: media.height,
          baseRung: result.rung,
        );
        if (!_current(binding)) return;
      }
      // No slot/profile write here. The owner selects a content media reference
      // and saves the whole document through the same global profile CAS.
      _pendingPublish = null;
      _confirmedPublish = (
        source: source,
        requestId: requestId,
        branchId: branch,
        backgroundMediaId: background && !banner ? result.media!.id : null,
        bannerMediaId: banner ? result.media!.id : null,
        bannerField: bannerField,
      );
      await _refreshConfirmed(binding);
    } else if (result.status == StorefrontPublishStatus.uncertain) {
      setState(() {
        _pendingPublish = (
          source: source,
          requestId: requestId,
          branchId: branch,
          background: background,
          bannerField: bannerField,
        );
        _busy = false;
        _message = 'publishUncertain';
      });
      widget.onBusyChanged(true);
    } else {
      setState(() {
        _pendingPublish = null;
        _message = 'unavailable';
      });
      _setBusy(false);
    }
  }

  String _mediaDimensions(
    StorefrontMediaRow media,
  ) => c('publishedDimensions').replaceAll(
    '{size}',
    '\u2066${dashboardCount(media.width)}×${dashboardCount(media.height)}\u2069',
  );

  Widget _publishedImages() {
    final rows = _media?.rows.where((row) => row.media.isLive).toList() ?? [];
    if (rows.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        // ExpansionTile retains its stateful body offstage. Resolve public
        // thumbnails only while the library is being shown.
        if (!TickerMode.valuesOf(context).enabled)
          return const SizedBox.shrink();
        final columns = constraints.maxWidth >= 780
            ? 3
            : constraints.maxWidth >= 500
            ? 2
            : 1;
        final width = (constraints.maxWidth - 8 * (columns - 1)) / columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final row in rows.take(_visibleMediaCount))
                  SizedBox(width: width, child: _mediaCard(row)),
              ],
            ),
            if (rows.length > _visibleMediaCount)
              TextButton(
                onPressed: () => setState(() => _visibleMediaCount += 6),
                child: Text(c('moreImages')),
              ),
          ],
        );
      },
    );
  }

  Widget _mediaCard(StorefrontContentMediaRow row) {
    // This list projects editorial derivatives and their actual uses. It does
    // not identify whether a product uses an Original or a prepared cutout.
    final labels = {
      for (final slot in row.media.inUse)
        c(slot == StorefrontSlot.logo ? 'storefrontLogo' : 'welcomeImage'),
      for (final use in row.contentInUse) c(use['kind']!),
    };
    return Card(
      key: ValueKey('content-published-image-${row.media.id}'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            if (widget.publicUrlFor != null) ...[
              SizedBox(
                width: 64,
                height: 60,
                child: Image.network(
                  widget.publicUrlFor!(row.media.objectKey).toString(),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels.isEmpty ? c('publishedImage') : labels.join(' · '),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    _mediaDimensions(row.media),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    row.media.id.substring(0, 8),
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _publication() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(c('publishHelp')),
      if (_media == null) Text(c('mediaUnavailable')),
      _publishedImages(),
      if (widget.publisher != null) ...[
        DropdownButtonFormField<String>(
          key: ValueKey('content-source-$_generation'),
          isExpanded: true,
          initialValue: _sourceId,
          items: [
            for (final source in _sources(widget.sources))
              DropdownMenuItem(value: source.id, child: Text(source.label)),
          ],
          onChanged: _editable && !_dirty
              ? (id) => setState(() => _sourceId = id)
              : null,
        ),
        TextButton(
          onPressed: _editable && !_dirty && _sourceId != null
              ? () => _publish()
              : null,
          child: Text(c('publish')),
        ),
      ],
    ],
  );
  @override
  Widget build(BuildContext context) {
    if (_branchHold)
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title('title'),
          Text(c('bindingChanged'), key: const Key('content-message')),
        ],
      );
    if (_read == null) return const LinearProgressIndicator();
    final status = _read!.status;
    final scoped = widget.topic != null;
    return Column(
      key: const Key('storefront-content-editor'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!scoped) ...[
          const Divider(height: 32),
          _title('title'),
          Text(c('help')),
        ] else if (widget.topic == SettingsTopic.colors ||
            widget.topic == SettingsTopic.featured)
          const Divider(height: 32),
        if (_message != null)
          Semantics(
            liveRegion: true,
            child: Text(c(_message!), key: const Key('content-message')),
          ),
        if (_invalidField != null)
          Text(c(_invalidField!), key: const Key('content-invalid-field')),
        if (status != StorefrontContentReadStatus.ok) ...[
          Text(
            c(switch (status) {
              StorefrontContentReadStatus.denied => 'denied',
              StorefrontContentReadStatus.notFound => 'missing',
              _ => 'loadFailed',
            }),
          ),
          TextButton(onPressed: _busy ? null : _load, child: Text(c('reload'))),
          if (widget.topic == SettingsTopic.media &&
              widget.profileMediaEditor != null)
            widget.profileMediaEditor!,
        ] else ...[
          for (final warning in _read!.snapshot!.warnings)
            Text(_warningText(warning)),
          // Reserve the notice's natural wrapped height so a profile edit
          // does not shift that editor while its picker is closing.
          Visibility(
            visible: !widget.enabled,
            maintainSize: !scoped,
            maintainAnimation: !scoped,
            maintainState: !scoped,
            child: Text(c('otherEdits')),
          ),
          if (_mediaPage)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final tab in _mediaTabs.entries)
                    ChoiceChip(
                      key: ValueKey('content-tab-${tab.key}'),
                      avatar: Icon(tab.value, size: 18),
                      label: Text(c(tab.key)),
                      selected: tab.key == _activeTab,
                      onSelected: !_editable || _dirty
                          ? null
                          : (_) => setState(() => _activeTab = tab.key),
                    ),
                ],
              ),
            ),
          if (!scoped || _mediaPage)
            _mediaTab(
              'welcomePageTitle',
              StorefrontSettingsGroup(
                key: const Key('content-group-welcome'),
                title: c('welcomePageTitle'),
                initiallyExpanded: true,
                focused: scoped,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(c('welcomePageHelp')),
                    Text(c('welcomeCopyHelp')),
                    TextField(
                      key: const Key('content-hero-headline'),
                      controller: _headline,
                      enabled: _editable,
                      decoration: InputDecoration(labelText: c('headline')),
                      onChanged: (value) {
                        if (!mounted || !_editable) return;
                        _change('hero_headline', value);
                        _put('hero.format', null);
                        _selection.clear();
                      },
                    ),
                    _text('hero_subline', 'subline', lines: 2),
                    StorefrontSettingsGroup(
                      key: const Key('content-group-welcome-options'),
                      title: c('welcomeMore'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _text('hero.eyebrow', 'eyebrow'),
                          _text('hero.footnote', 'footnote'),
                          _formatEditor(),
                          Text(c('welcomeSharedTextHelp')),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    _welcomeVideoEditor(),
                    if (widget.welcomeImageEditor case final buildImage?) ...[
                      const Divider(height: 24),
                      Text(
                        c('welcomeImageTitle'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      buildImage(
                        enabled: _editable,
                        contentDirty: _dirty,
                        prepareSave: _prepareWelcomeImageSave,
                      ),
                      if (widget.bannerPreviewProfile?.mediaIdFor(
                                StorefrontSlot.hero,
                              ) !=
                              null &&
                          (_draft?['appearance']
                                  as Map?)?['welcome_media_type'] !=
                              'image')
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            key: const Key('content-welcome-use-image'),
                            onPressed: _editable
                                ? () => _changeAppearance(
                                    'welcome_media_type',
                                    'image',
                                  )
                                : null,
                            icon: const Icon(Icons.image_outlined),
                            label: Text(c('welcomeUseImage')),
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    if (_dirty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          c('welcomeUnsaved'),
                          key: const Key('content-welcome-unsaved'),
                        ),
                      )
                    else if (_message == 'saved')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          c('welcomeSaved'),
                          key: const Key('welcome-save-status'),
                        ),
                      ),
                    FilledButton.icon(
                      key: const Key('content-welcome-save'),
                      onPressed: _editable && _dirty ? () => _save() : null,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(c('welcomeSave')),
                    ),
                  ],
                ),
              ),
            ),
          if (_shows(SettingsTopic.colors))
            StorefrontSettingsGroup(
              key: const Key('content-group-appearance'),
              focused: scoped,
              title: c('appearance'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _siteTheme(),
                  Text(c('appearanceHelp')),
                  _appearanceColor('text_color', 'appearanceTextColor'),
                  _appearanceColor(
                    'button_text_color',
                    'appearanceButtonTextColor',
                  ),
                  _appearanceFont(),
                ],
              ),
            ),
          if (!scoped || _mediaPage)
            _mediaTab(
              'menuBannerTitle',
              StorefrontSettingsGroup(
                key: const Key('content-group-menu-banner'),
                focused: scoped,
                title: c('menuBannerTitle'),
                child: StorefrontMenuBannerEditor(
                  appearance: _draft?['appearance'] as Map?,
                  media: _media?.rows ?? const [],
                  editable: _editable,
                  onChanged: _changeAppearance,
                  publicUrlFor: widget.publicUrlFor,
                  previewIdentity:
                      '${widget.savedBranchId}|${widget.profileVersion}|${widget.bannerPreviewProfile?.slug}',
                  loadPreview: widget.loadBannerPreview,
                  previewDataFor: widget.bannerPreviewProfile == null
                      ? null
                      : (published) => storefrontBannerPreviewData(
                          profile: widget.bannerPreviewProfile!,
                          document: _draft ?? const {},
                          publishedMenu: published,
                          logoUrl: widget.bannerPreviewLogoUrl,
                          colorSample: widget.colorSample,
                          locale: AppLocalizations.of(context).localeName,
                        ),
                  onUpload:
                      _editable &&
                          !_dirty &&
                          widget.backgroundUpload?.supported == true &&
                          widget.publisher != null
                      ? () => _uploadMenuBackground(banner: true)
                      : null,
                  desktopQualityMessage:
                      _backgroundQuality != null &&
                          _backgroundQuality!.mediaId ==
                              (_draft?['appearance']
                                  as Map?)?['menu_banner_desktop_media_id']
                      ? _backgroundQualityText()
                      : null,
                  onDesktopUpload:
                      _editable &&
                          !_dirty &&
                          widget.backgroundUpload?.supported == true &&
                          widget.publisher != null
                      ? () => _uploadMenuBackground(banner: true, desktop: true)
                      : null,
                ),
              ),
            ),
          if (!scoped || _mediaPage)
            _mediaTab(
              'backgroundAndScene',
              StorefrontSettingsGroup(
                key: const Key('content-group-background'),
                focused: _mediaPage,
                title: c('backgroundAndScene'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_menuBackground(), _scenePreset()],
                ),
              ),
            ),
          if (_shows(SettingsTopic.content) || _shows(SettingsTopic.featured))
            StorefrontSettingsGroup(
              key: const Key('content-group-editorial'),
              focused: scoped,
              title: c('editorialSettings'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_shows(SettingsTopic.content)) ...[
                    _announcement(),
                    const SizedBox(height: 12),
                    _select('hero.mode', 'featuredIntro', [
                      DropdownMenuItem(
                        value: 'editorial',
                        child: Text(c('noFeaturedDish')),
                      ),
                      DropdownMenuItem(
                        value: 'item',
                        child: Text(c('chooseFeaturedDish')),
                      ),
                    ], nullable: false),
                    if (_get('hero.mode') == 'item') ...[
                      if ((_draft?['appearance']
                              as Map?)?['menu_intro_visible'] ==
                          false)
                        Text(
                          c('featuredIntroHidden'),
                          key: const Key('content-featured-intro-hidden'),
                        ),
                      _select(
                        'hero.item_id',
                        'item',
                        _options(_catalog?.items ?? []),
                      ),
                      if (_get('hero.item_id') != null)
                        _text('hero.stamp', 'stamp'),
                    ],
                    _module('promo'),
                    _module('story'),
                  ],
                  if (_shows(SettingsTopic.featured)) ...[
                    _presentations(true),
                    _presentations(false),
                  ],
                ],
              ),
            ),
          if (!scoped || _mediaPage)
            _mediaTab(
              'publishedImages',
              StorefrontSettingsGroup(
                key: const Key('content-group-media'),
                focused: scoped,
                title: c('publishedImages'),
                child: _publication(),
              ),
            ),
          if (widget.profileMediaEditor case final editor?)
            _mediaTab('websiteLogo', editor),
          Wrap(
            spacing: 8,
            children: [
              if (!_mediaPage ||
                  (_activeTab != 'welcomePageTitle' &&
                      (_activeTab != 'websiteLogo' || _dirty)))
                FilledButton(
                  key: const Key('content-save'),
                  onPressed: _editable && _dirty ? () => _save() : null,
                  child: Text(c('save')),
                ),
              if (_pending != null)
                OutlinedButton(
                  key: const Key('content-retry-save'),
                  onPressed: _busy || _bindingHold
                      ? null
                      : () => _save(replay: true),
                  child: Text(c('retry')),
                ),
              if (_pendingPublish != null)
                TextButton(
                  key: const Key('content-retry-publish'),
                  onPressed: _busy || _bindingHold
                      ? null
                      : () => _publish(replay: true),
                  child: Text(c('retry')),
                ),
              if (_confirmedSave != null || _confirmedPublish != null)
                TextButton(
                  key: const Key('content-resume-read'),
                  onPressed: _busy || _bindingHold
                      ? null
                      : _resumeConfirmedRead,
                  child: Text(c('resumeRead')),
                ),
              TextButton(
                onPressed:
                    _busy ||
                        _welcomeVideoBusy ||
                        _pending != null ||
                        _pendingPublish != null ||
                        _confirmedSave != null ||
                        _confirmedPublish != null
                    ? null
                    : _reload,
                child: Text(c('reload')),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
