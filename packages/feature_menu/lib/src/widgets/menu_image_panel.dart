import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/menu_image_path.dart';
import '../data/menu_image_storage.dart';
import '../data/picked_menu_image.dart';
import '../data/signed_url_cache.dart';
import '../models/menu_entity_type.dart';
import '../models/menu_item.dart';
import '../models/menu_write_failure.dart';
import '../models/menu_write_result.dart';
import '../state/menu_providers.dart';
import 'menu_components.dart';
import 'menu_l10n.dart';

/// A client-side validation / flow problem in the image panel.
enum _PanelIssue {
  invalidType,
  tooLarge,
  uploadFailed,
  pickerFailed,
  uncertain,
}

/// The REAL item-image panel (menu/media sprint — replaces the RF-111 gated
/// shell). Pick a file (zero-dependency web picker) -> validate against the
/// RF-110 bucket rules -> local preview -> on explicit confirm: upload to a
/// fresh `buildMenuImageObjectKey` then persist `image_path` via the item
/// upsert. REPLACE uploads a new image id + persists; REMOVE persists null +
/// best-effort deletes the blob. Existing images preview via a short-lived
/// signed URL (private bucket — D-032; never a public URL).
///
/// HONESTY RULES: nothing claims success before BOTH the storage upload and
/// the RPC persist succeed; storage/persist failures render a visible danger
/// notice; a surface without wired storage shows an explicit "not connected"
/// state; the demo surface labels itself "not uploaded to a server".
class MenuImagePanel extends ConsumerStatefulWidget {
  const MenuImagePanel({
    required this.item,
    this.disabled = false,
    this.onPendingChanged,
    this.onBusyChanged,
    super.key,
  });

  /// The item being edited — callers must pass the FRESHEST snapshot row so
  /// [MenuItem.imagePath] reflects the latest persisted state.
  final MenuItem item;
  final bool disabled;
  final ValueChanged<bool>? onPendingChanged;
  final ValueChanged<bool>? onBusyChanged;

  @override
  ConsumerState<MenuImagePanel> createState() => _MenuImagePanelState();
}

class _MenuImagePanelState extends ConsumerState<MenuImagePanel> {
  PickedMenuImage? _picked;
  MenuItem? _pickedFor;
  bool _busy = false;
  bool get _locked => _busy || widget.disabled;
  _PanelIssue? _issue;
  MenuWriteFailure? _persistFailure;

  @override
  void didUpdateWidget(MenuImagePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.item, after = widget.item;
    if (before.id == after.id &&
        before.organizationId == after.organizationId &&
        before.restaurantId == after.restaurantId &&
        before.branchId == after.branchId)
      return;
    // Never show privately picked bytes in a different item or scope.
    _picked = null;
    _pickedFor = null;
    _issue = null;
    _persistFailure = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_busy && _picked == null) {
        widget.onPendingChanged?.call(false);
      }
    });
  }

  String _t(String en, String ar, String he) =>
      switch (Localizations.localeOf(context).languageCode) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };

  void _begin() {
    setState(() {
      _busy = true;
      _issue = null;
      _persistFailure = null;
    });
    widget.onPendingChanged?.call(true);
    widget.onBusyChanged?.call(true);
  }

  void _finish() {
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onBusyChanged?.call(false);
    widget.onPendingChanged?.call(_picked != null);
  }

  bool _sameTarget(MenuItem before) {
    if (!mounted) return false;
    final item = widget.item;
    final scope = ref.read(menuScopeProvider);
    return !item.isDeleted &&
        item.id == before.id &&
        item.imagePath == before.imagePath &&
        item.organizationId == before.organizationId &&
        item.restaurantId == before.restaurantId &&
        item.branchId == before.branchId &&
        scope.organizationId == before.organizationId &&
        scope.restaurantId == before.restaurantId &&
        scope.branchId == before.branchId;
  }

  // EGRESS-REMEDIATION-001: the editor preview reuses the SAME shared
  // expiry-aware signed-URL cache as the catalog thumbnails (keyed per
  // storage backend + object path), so opening an item's editor no longer
  // mints a second token — and therefore no longer re-downloads bytes the
  // thumbnail already fetched under the identical URL. A replaced image has a
  // new versioned path, so it still resolves fresh immediately.
  Future<Uri> _signedUrl(MenuImageStorage storage, String path) =>
      signedUrlCacheFor(storage).resolve(
        path,
        validity: kSignedUrlValidity,
        sign: () =>
            storage.createSignedUrl(path, expiresIn: kSignedUrlValidity),
      );

  Future<void> _pick() async {
    if (_locked) return;
    final item = widget.item;
    _begin();
    try {
      final picked = await ref.read(menuImageFilePickerProvider)();
      if (!mounted || picked == null) return;
      if (!_sameTarget(item)) {
        _persistFailure = const MenuItemChanged();
        return;
      }
      if (!isAllowedMenuImageMime(picked.mimeType)) {
        _issue = _PanelIssue.invalidType;
      } else if (!isWithinMenuImageSizeLimit(picked.bytes.length)) {
        _issue = _PanelIssue.tooLarge;
      } else {
        _pickedFor = item;
        _picked = picked;
      }
    } catch (_) {
      _issue = _PanelIssue.pickerFailed;
    } finally {
      _finish();
    }
  }

  static String _extensionFor(String mimeType) =>
      switch (mimeType.trim().toLowerCase()) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };

  Future<void> _removeImage(MenuImageStorage storage) async {
    final item = widget.item;
    if (item.imagePath == null || _locked) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.menuImageRemoveAction),
          content: Text(
            _t(
              'Remove the original from restaurant devices? The website photo and its cutout may also disappear.',
              'إزالة الصورة الأصلية من أجهزة المطعم؟ قد تختفي أيضًا صورة الموقع والقص المرتبط بها.',
              'להסיר את תמונת המקור ממכשירי העסק? גם תמונת האתר והחיתוך שלה עשויים להיעלם.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.menuCancelAction),
            ),
            FilledButton(
              key: const ValueKey('menu-image-remove-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.menuImageRemoveAction),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true || _locked) return;
    await _persist(storage, item);
  }

  Future<void> _persist(
    MenuImageStorage storage,
    MenuItem item, {
    PickedMenuImage? picked,
  }) async {
    if (_locked) return;
    _begin();
    String? uploaded;
    var sent = false;
    try {
      if (!_sameTarget(item)) {
        _persistFailure = const MenuItemChanged();
        return;
      }
      if (picked != null) {
        final key = buildMenuImageObjectKey(
          organizationId: item.organizationId,
          restaurantId: item.restaurantId,
          branchId: item.branchId,
          menuItemId: item.id,
          imageId: RandomImageIdGenerator().newImageId(),
          extension: _extensionFor(picked.mimeType),
        );
        final result = await storage.upload(
          objectKey: key,
          bytes: picked.bytes,
          mimeType: picked.mimeType,
        );
        if (result.objectKey != key) {
          _issue = _PanelIssue.uploadFailed;
          return;
        }
        uploaded = key;
        if (!_sameTarget(item)) {
          _persistFailure = const MenuItemChanged();
          return;
        }
      }
      final controller = ref.read(menuWriteControllerProvider);
      sent = true;
      final outcome = await controller.updateItemImage(
        expectedItem: item,
        imagePath: uploaded,
      );
      outcome.fold(
        (result) {
          if (result.id != item.id ||
              result.entity != MenuEntityType.item ||
              result.action != MenuWriteAction.updated) {
            _issue = _PanelIssue.uncertain;
            return;
          }
          final oldPath = item.imagePath;
          if (oldPath != null &&
              oldPath != uploaded &&
              _belongsTo(item, oldPath)) {
            unawaited(_bestEffortRemove(storage, oldPath));
          }
          _picked = null;
          _pickedFor = null;
        },
        (failure) {
          if (failure is MenuPermissionDenied ||
              failure is MenuValidationRejected ||
              failure is MenuReorderInProgress) {
            // A definite refusal cannot have installed this new pointer.
            sent = false;
            _persistFailure = failure;
          } else {
            // A lost reply can follow a successful commit. Never delete either
            // object or retry the pointer write automatically in this case.
            _issue = _PanelIssue.uncertain;
          }
        },
      );
    } catch (_) {
      _issue = sent ? _PanelIssue.uncertain : _PanelIssue.uploadFailed;
    } finally {
      if (!sent && uploaded != null) {
        unawaited(_bestEffortRemove(storage, uploaded));
      }
      if (mounted && _issue == _PanelIssue.uncertain) {
        _picked = null;
        _pickedFor = null;
        ref.invalidate(menuSnapshotProvider);
      }
      _finish();
    }
  }

  static bool _belongsTo(MenuItem item, String path) {
    final filename = path.split('/').last;
    final match = RegExp(
      r'^([\da-fA-F-]{36})\.(png|jpg|jpeg|webp)$',
    ).firstMatch(filename);
    return match != null &&
        path ==
            buildMenuImageObjectKey(
              organizationId: item.organizationId,
              restaurantId: item.restaurantId,
              branchId: item.branchId,
              menuItemId: item.id,
              imageId: match.group(1)!,
              extension: match.group(2)!,
            );
  }

  static Future<void> _bestEffortRemove(
    MenuImageStorage storage,
    String path,
  ) async {
    try {
      await storage.remove(path);
    } catch (_) {
      // Best-effort only: the pointer state is already correct.
    }
  }

  String? _errorText(AppLocalizations l10n) {
    final issue = _issue;
    if (issue != null) {
      return switch (issue) {
        _PanelIssue.invalidType => l10n.menuImageInvalidType,
        _PanelIssue.tooLarge => l10n.menuImageTooLarge,
        _PanelIssue.uploadFailed => l10n.menuImageUploadFailed,
        _PanelIssue.pickerFailed => _t(
          'Could not open the photo. Choose another file.',
          'تعذّر فتح الصورة. اختر ملفًا آخر.',
          'לא ניתן לפתוח את התמונה. בחרו קובץ אחר.',
        ),
        _PanelIssue.uncertain => _t(
          'Could not confirm the change. Check the saved photo before trying again.',
          'تعذّر تأكيد التغيير. افحص الصورة المحفوظة قبل المحاولة مجددًا.',
          'לא ניתן לאשר את השינוי. בדקו את התמונה השמורה לפני ניסיון נוסף.',
        ),
      };
    }
    final failure = _persistFailure;
    if (failure != null) return l10n.menuWriteFailureText(failure);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final config = ref.watch(menuImageStorageProvider);

    if (config == null) {
      // Honest state: no image storage is wired for this surface.
      return MenuSectionCard(
        title: l10n.menuImageHeading,
        icon: Icons.image_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.menuImageDeferredTitle,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: RestoflowSpacing.xs),
            Text(
              l10n.menuImageDeferredBody,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final pickerSupported = ref.watch(menuImagePickerSupportedProvider);
    final preview = _preview(context, config.storage);
    final controls = _controls(context, l10n, theme, config, pickerSupported);

    final panel = MenuSectionCard(
      title: l10n.menuImageHeading,
      icon: Icons.image_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 480) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                preview,
                const SizedBox(height: RestoflowSpacing.md),
                controls,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              preview,
              const SizedBox(width: RestoflowSpacing.lg),
              Expanded(child: controls),
            ],
          );
        },
      ),
    );
    final extension = config.editorExtension;
    return extension == null
        ? panel
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              panel,
              const SizedBox(height: RestoflowSpacing.md),
              ExcludeFocus(
                excluding: _locked || _picked != null,
                child: IgnorePointer(
                  ignoring: _locked || _picked != null,
                  child: Opacity(
                    opacity: _locked || _picked != null ? .55 : 1,
                    child: extension(context, widget.item),
                  ),
                ),
              ),
            ],
          );
  }

  Widget _controls(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    MenuImageStorageConfig config,
    bool pickerSupported,
  ) {
    final item = widget.item;
    final errorText = _errorText(l10n);
    final actions = <Widget>[];
    if (_picked != null) {
      actions.addAll([
        FilledButton.icon(
          key: const ValueKey('menu-image-save'),
          onPressed: _locked
              ? null
              : () => _persist(config.storage, _pickedFor!, picked: _picked!),
          icon: const Icon(Icons.cloud_upload_outlined, size: 18),
          label: Text(l10n.menuImageSaveAction),
        ),
        TextButton(
          key: const ValueKey('menu-image-cancel'),
          onPressed: _locked
              ? null
              : () {
                  setState(() {
                    _picked = null;
                    _pickedFor = null;
                    _issue = null;
                    _persistFailure = null;
                  });
                  widget.onPendingChanged?.call(false);
                },
          child: Text(l10n.menuCancelAction),
        ),
      ]);
    } else {
      if (pickerSupported) {
        actions.add(
          FilledButton.tonalIcon(
            key: const ValueKey('menu-image-pick'),
            onPressed: _locked ? null : _pick,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
            label: Text(
              item.imagePath == null
                  ? l10n.menuImagePickAction
                  : l10n.menuImageReplaceAction,
            ),
          ),
        );
      }
      if (item.imagePath != null) {
        actions.add(
          TextButton.icon(
            key: const ValueKey('menu-image-remove'),
            onPressed: _locked ? null : () => _removeImage(config.storage),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: Text(l10n.menuImageRemoveAction),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _t(
            'Original · POS and kiosk',
            'الأصل · الكاشير والكيوسك',
            'מקור · קופה וקיוסק',
          ),
          style: theme.textTheme.titleSmall,
        ),
        if (_picked != null)
          Text(
            item.imagePath == null
                ? _t(
                    'Preview only. Save the photo separately.',
                    'معاينة فقط. احفظ الصورة بشكل منفصل.',
                    'תצוגה מקדימה בלבד. שמרו את התמונה בנפרד.',
                  )
                : _t(
                    'Replacing the original may hide the current website photo and cutout. Save here, then publish the website photo again.',
                    'استبدال الأصل قد يخفي صورة الموقع والقص الحالي. احفظ الصورة هنا ثم أعد نشر صورة الموقع.',
                    'החלפת המקור עלולה להסתיר את תמונת האתר והחיתוך הקיים. שמרו כאן ואז פרסמו שוב את תמונת האתר.',
                  ),
            key: const ValueKey('menu-image-preview-note'),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: RestoflowSpacing.sm),
        if (errorText != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsetsDirectional.all(RestoflowSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(RestoflowRadii.sm),
            ),
            child: Text(
              errorText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          const SizedBox(height: RestoflowSpacing.sm),
        ],
        if (_busy) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: RestoflowSpacing.sm),
        ],
        Wrap(
          spacing: RestoflowSpacing.sm,
          runSpacing: RestoflowSpacing.xs,
          children: actions,
        ),
        if (!pickerSupported) ...[
          const SizedBox(height: RestoflowSpacing.sm),
          Text(
            l10n.menuImageUnsupportedPlatform,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (config.isDemo) ...[
          const SizedBox(height: RestoflowSpacing.sm),
          Text(
            l10n.menuImageDemoNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _preview(BuildContext context, MenuImageStorage storage) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final picked = _picked;
    if (picked != null) {
      return _previewFrame(
        theme,
        Image.memory(
          picked.bytes,
          width: 132,
          height: 132,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) =>
              _placeholderContent(theme, Icons.broken_image_outlined, null),
        ),
      );
    }
    final imagePath = widget.item.imagePath;
    if (imagePath != null) {
      return _previewFrame(
        theme,
        FutureBuilder<Uri>(
          key: ValueKey(imagePath),
          future: _signedUrl(storage, imagePath),
          builder: (context, snapshot) {
            final url = snapshot.data;
            if (url != null) {
              return Image.network(
                url.toString(),
                width: 132,
                height: 132,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    _placeholderContent(
                      theme,
                      Icons.broken_image_outlined,
                      l10n.menuImageLoadError,
                    ),
              );
            }
            if (snapshot.hasError) {
              return _placeholderContent(
                theme,
                Icons.broken_image_outlined,
                l10n.menuImageLoadError,
              );
            }
            return const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
        ),
      );
    }
    return _previewFrame(
      theme,
      _placeholderContent(
        theme,
        Icons.add_photo_alternate_outlined,
        l10n.menuImageEmptyHint,
      ),
    );
  }

  Widget _previewFrame(ThemeData theme, Widget child) {
    return Container(
      width: 132,
      height: 132,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(RestoflowRadii.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _placeholderContent(ThemeData theme, IconData icon, String? caption) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 34, color: theme.colorScheme.onSurfaceVariant),
        if (caption != null) ...[
          const SizedBox(height: RestoflowSpacing.sm),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: RestoflowSpacing.xs,
            ),
            child: Text(
              caption,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
