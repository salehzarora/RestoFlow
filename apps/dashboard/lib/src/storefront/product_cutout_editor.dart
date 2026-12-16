import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'product_cutout_gateway.dart';
import 'product_cutout_processor.dart';
import 'ready_product_photo.dart';

enum _Photo { original, cutout, ready }

/// Product-only, local candidate review. Private source upload remains owned
/// by MenuImagePanel. Optional removal runs only after explicit intent;
/// ordinary Original review/publication never invokes the processor.
class ProductCutoutEditor extends StatefulWidget {
  const ProductCutoutEditor({
    super.key,
    required this.item,
    required this.gateway,
    this.processor,
    this.pickPhoto,
    this.preparePhoto,
    this.removalEnabled = const bool.fromEnvironment(
      'SF_PRODUCT_CUTOUT_REVIEW',
    ),
  });
  final MenuItem item;
  final ProductCutoutGateway gateway;
  final ProductCutoutProcessor? processor;
  final Future<PickedMenuImage?> Function()? pickPhoto;
  final Future<ProductCutoutCandidate> Function(PickedMenuImage)? preparePhoto;
  final bool removalEnabled;
  @override
  State<ProductCutoutEditor> createState() => _ProductCutoutEditorState();
}

class _ProductCutoutEditorState extends State<ProductCutoutEditor> {
  late final ProductCutoutProcessor _processor =
      widget.processor ?? createProductCutoutProcessor();
  ProductCutoutOriginal? _original;
  // A separately supplied photo does not share the original's coordinate
  // system. Never pass it to the guided mask editor as a cutout.
  ProductCutoutCandidate? _candidate, _readyPhoto;
  _Photo _choice = _Photo.original;

  ProductCutoutCandidate? get _selected => switch (_choice) {
    _Photo.original => null,
    _Photo.cutout => _candidate,
    _Photo.ready => _readyPhoto,
  };

  bool get _canPick => widget.pickPhoto != null || menuImagePickerSupported;
  bool _loadingOriginal = false,
      _processing = false,
      _saving = false,
      _publishingDetail = false,
      _importing = false,
      _dark = false;
  int _generation = 0;
  String? _error, _stage, _requestId;
  String? _detailRequestId, _publishedDetailProof;
  ProductCutoutPublishStatus? _detailStatus;
  String? _publishedSelectionProof;
  ProductCutoutCandidate? _publishedImage;
  ProductCutoutPublishStatus? _status;

  bool get _locked =>
      _importing ||
      _loadingOriginal ||
      _processing ||
      _saving ||
      _status == ProductCutoutPublishStatus.uncertain ||
      _detailStatus == ProductCutoutPublishStatus.uncertain;

  bool get _alreadyPublished =>
      _original != null &&
      _publishedSelectionProof == _original!.sourceGeneration &&
      identical(_publishedImage, _selected);

  String _t(String en, String ar, String he) =>
      switch (Localizations.localeOf(context).languageCode) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };

  @override
  void didUpdateWidget(ProductCutoutEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.imagePath != widget.item.imagePath ||
        oldWidget.item.id != widget.item.id ||
        oldWidget.item.organizationId != widget.item.organizationId ||
        oldWidget.item.restaurantId != widget.item.restaurantId ||
        oldWidget.item.branchId != widget.item.branchId ||
        oldWidget.removalEnabled != widget.removalEnabled) {
      _cancel();
      _saving = false;
      _publishingDetail = false;
      _original = null;
      _candidate = _readyPhoto = null;
      _status = null;
      _requestId = null;
      _detailRequestId = _publishedDetailProof = null;
      _detailStatus = null;
      _publishedSelectionProof = null;
      _publishedImage = null;
      _choice = _Photo.original;
      final generation = _generation;
      if (widget.item.imagePath != null)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && generation == _generation) _loadOriginal();
        });
    }
  }

  // Selection version advances on publication; it is not source identity.
  // A same-key overwrite must never rebind an old candidate to a fresh proof.
  // Compare both the authoritative source snapshot and the downloaded bytes.
  bool _sameSource(ProductCutoutOriginal before, ProductCutoutOriginal after) {
    if (before.sourceKey != after.sourceKey ||
        before.mimeType != after.mimeType ||
        !listEquals(before.bytes, after.bytes))
      return false;
    try {
      final oldProof = jsonDecode(before.sourceGeneration);
      final newProof = jsonDecode(after.sourceGeneration);
      if (oldProof is! Map ||
          newProof is! Map ||
          oldProof['source_snapshot'] is! Map ||
          newProof['source_snapshot'] is! Map)
        return false;
      Object? canonical(Object? value) {
        if (value is Map) {
          final keys = value.keys.cast<String>().toList()..sort();
          return {for (final key in keys) key: canonical(value[key])};
        }
        if (value is List) return value.map(canonical).toList();
        return value;
      }

      return jsonEncode(canonical(oldProof['source_snapshot'])) ==
          jsonEncode(canonical(newProof['source_snapshot']));
    } catch (_) {
      return false; // An unreadable proof requires fresh processing/review.
    }
  }

  void _cancel() {
    _generation++;
    _importing = false;
    if (_processing) _processor.cancel();
    _loadingOriginal = false;
    _processing = false;
    _stage = null;
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  void _select(_Photo photo) {
    if (_locked || photo == _choice) return;
    setState(() {
      _choice = photo;
      _status = null;
      _error = null;
      _requestId = null;
    });
  }

  void _restorePublished(ProductCutoutOriginal original) {
    if (original.selectionStale) {
      _publishedSelectionProof = null;
      _publishedImage = null;
      return;
    }
    if (original.selectedOriginal) {
      _publishedSelectionProof = original.sourceGeneration;
      _publishedImage = null;
      return;
    }
    final saved = original.selectedCutout;
    if (saved == null || _publishedSelectionProof != null) return;
    if (isReadyProductPhoto(saved.bytes)) {
      _readyPhoto ??= saved;
      if (identical(_readyPhoto, saved)) _choice = _Photo.ready;
    } else if (widget.removalEnabled) {
      _candidate ??= saved;
      if (identical(_candidate, saved)) _choice = _Photo.cutout;
    }
    _publishedSelectionProof = original.sourceGeneration;
    _publishedImage = saved;
  }

  void _discardReadyPhoto() {
    if (_locked) return;
    setState(() {
      final saved = _publishedImage;
      _readyPhoto = saved != null && isReadyProductPhoto(saved.bytes)
          ? saved
          : null;
      _choice = _readyPhoto != null
          ? _Photo.ready
          : saved != null && identical(saved, _candidate)
          ? _Photo.cutout
          : _Photo.original;
      _error = _requestId = null;
      _status = null;
    });
  }

  Future<void> _pickReadyPhoto() async {
    if (_locked || !_canPick || widget.item.imagePath == null) return;
    final generation = ++_generation;
    final item = widget.item;
    bool current() => mounted && generation == _generation;
    setState(() {
      _importing = true;
      _error = null;
      _stage = 'choosing-photo';
    });
    try {
      // The file dialog must open in the pointer event, before any RPC.
      final picked = await (widget.pickPhoto ?? pickMenuImageFile)();
      if (!current() || picked == null) return;
      if (!isAllowedMenuImageMime(picked.mimeType) ||
          !isWithinMenuImageSizeLimit(picked.bytes.length)) {
        throw const FormatException('invalid photo');
      }
      setState(() => _stage = 'preparing-photo');
      final photo = await (widget.preparePhoto ?? prepareReadyProductPhoto)(
        picked,
      );
      if (!current()) return;
      if (photo.mimeType != 'image/png' ||
          !isWithinMenuImageSizeLimit(photo.bytes.length)) {
        throw const FormatException('invalid prepared photo');
      }
      // Keep an existing proof, so another manager's intervening change is
      // caught by publish instead of silently rebinding a local selection.
      setState(() => _stage = 'loading-original');
      final original =
          _original ??
          await widget.gateway.loadOriginal(item, includeSelectedCutout: true);
      if (!current()) return;
      if (original.sourceKey != item.imagePath)
        throw StateError('Source changed');
      setState(() {
        _original = original;
        _restorePublished(original);
        final published = _publishedImage;
        _readyPhoto =
            published != null &&
                listEquals(published.bytes, photo.bytes) &&
                isReadyProductPhoto(published.bytes)
            ? published
            : photo;
        _choice = _Photo.ready;
        _requestId = null;
        _status = null;
      });
    } catch (_) {
      if (current()) {
        setState(
          () => _error = _stage == 'loading-original'
              ? _t(
                  'Could not verify the saved original. Reload it and try again.',
                  'تعذّر التحقق من الصورة الأصلية. حمّل الأصل ثم حاول مجددًا.',
                  'לא ניתן לאמת את התמונה המקורית. טענו את המקור ונסו שוב.',
                )
              : _t(
                  'Choose a valid, still PNG, JPEG or WebP photo up to 5 MB. Try a smaller size if needed.',
                  'اختر صورة ثابتة صالحة بصيغة PNG أو JPEG أو WebP حتى 5 ميغابايت. جرّب أبعادًا أصغر عند الحاجة.',
                  'בחרו תמונה תקינה ללא הנפשה מסוג PNG, JPEG או WebP עד 5 מ״ב. במידת הצורך נסו ממדים קטנים יותר.',
                ),
        );
      }
    } finally {
      if (current()) {
        setState(() {
          _importing = false;
          _stage = null;
        });
      }
    }
  }

  Future<void> _prepare() => _loadOriginal(prepareRemoval: true);

  Future<void> _loadOriginal({
    bool prepareRemoval = false,
    bool reviewSelection = false,
  }) async {
    if (_locked || widget.item.imagePath == null) return;
    final generation = ++_generation;
    setState(() {
      _loadingOriginal = true;
      _error = null;
      _status = null;
      _detailStatus = null;
      _stage = 'loading-original';
    });
    try {
      final original = await widget.gateway.loadOriginal(
        widget.item,
        includeSelectedCutout: prepareRemoval || reviewSelection,
      );
      if (!mounted || generation != _generation) return;
      if (original.sourceKey != widget.item.imagePath)
        throw StateError('Source changed');
      final sameSource = _original != null && _sameSource(_original!, original);
      final unchanged =
          sameSource &&
          _original!.selectedDerivativeId == original.selectedDerivativeId;
      setState(() {
        if (!sameSource) {
          _publishedDetailProof = null;
        } else if (_publishedDetailProof == _original!.sourceGeneration) {
          _publishedDetailProof = original.sourceGeneration;
        }
        _original = original;
        if (!unchanged) {
          _candidate = _readyPhoto = null;
          _choice = _Photo.original;
          _publishedSelectionProof = null;
          _publishedImage = null;
        }
        _restorePublished(original);
        _requestId = null;
        _loadingOriginal = false;
        _stage = null;
      });
      // A valid candidate belongs only to this source and editor session.
      // Revalidating/reviewing it must not download the model or infer again.
      if (!prepareRemoval || !widget.removalEnabled || _candidate != null)
        return;
      setState(() {
        _processing = true;
        _stage = 'preparing';
      });
      final candidate = await _processor.process(
        original.bytes,
        original.mimeType,
        onProgress: (stage) {
          if (mounted && generation == _generation)
            setState(() => _stage = stage);
        },
      );
      if (!mounted || generation != _generation) return;
      setState(() => _candidate = candidate);
    } catch (_) {
      if (mounted && generation == _generation)
        setState(
          () => _error = _stage == 'loading-original'
              ? _t(
                  'The original photo could not be loaded. Ordinary upload is still available. Try loading Original again.',
                  'تعذر تحميل الصورة الأصلية. رفع الصور المعتاد ما زال متاحًا. حاول تحميل الأصل مجددًا.',
                  'לא ניתן לטעון את התמונה המקורית. העלאה רגילה עדיין זמינה. נסו לטעון שוב את המקור.',
                )
              : _stage == 'unavailable-device'
              ? _t(
                  'Local background removal is not supported on this device. Your original is safe. Use ordinary upload or publish Original.',
                  'إزالة الخلفية المحلية غير مدعومة على هذا الجهاز. الصورة الأصلية محفوظة. يمكنك رفع الصورة كالمعتاد أو نشر الأصل.',
                  'הסרת רקע מקומית אינה נתמכת במכשיר זה. המקור נשמר. אפשר להעלות תמונה כרגיל או לפרסם את המקור.',
                )
              : _t(
                  'Background removal could not finish. Your original is safe. Retry or keep Original.',
                  'تعذرت إزالة الخلفية. الصورة الأصلية محفوظة. أعد المحاولة أو احتفظ بالأصل.',
                  'הסרת הרקע לא הושלמה. המקור נשמר. נסו שוב או שמרו את המקור.',
                ),
        );
    } finally {
      if (mounted && generation == _generation)
        setState(() {
          _loadingOriginal = false;
          _processing = false;
          _stage = null;
        });
    }
  }

  Future<void> _editCutout() async {
    final original = _original, candidate = _candidate;
    if (_locked ||
        !widget.removalEnabled ||
        _choice == _Photo.ready ||
        original == null ||
        candidate == null) {
      return;
    }
    final generation = _generation;
    final languageCode = _t('en', 'ar', 'he');
    setState(() {
      _processing = true;
      _stage = 'editing';
      _error = null;
    });
    try {
      final edited = await _processor.edit(
        original.bytes,
        candidate,
        languageCode,
      );
      if (!mounted || generation != _generation || edited == null) return;
      setState(() {
        _candidate = edited;
        _choice = _Photo.cutout;
        _status = null;
        _requestId = null;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = _t(
            'The cutout editor could not finish. Try editing again.',
            'تعذّر إكمال تعديل القص. يمكنك إعادة المحاولة.',
            'לא ניתן להשלים את עריכת החיתוך. אפשר לנסות שוב.',
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _processing = false;
          _stage = null;
        });
      }
    }
  }

  Future<void> _publish() async {
    final original = _original;
    final selected = _selected;
    if (original == null ||
        _importing ||
        _detailStatus == ProductCutoutPublishStatus.uncertain ||
        _alreadyPublished ||
        _saving ||
        _loadingOriginal ||
        _processing ||
        (_choice == _Photo.cutout && !widget.removalEnabled) ||
        (_choice != _Photo.original && selected == null))
      return;
    final generation = _generation;
    final item = widget.item;
    _requestId ??= RandomImageIdGenerator().newImageId();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await widget.gateway.publish(
        item: item,
        original: original,
        requestId: _requestId!,
        candidateBytes: selected?.bytes,
        candidateMimeType: selected?.mimeType,
      );
      if (!mounted || generation != _generation) return;
      ProductCutoutOriginal? refreshed;
      if (result.status == ProductCutoutPublishStatus.published) {
        // Publication advances the authoritative selection version. Keep the
        // accepted local candidate, but refresh its source proof before the
        // next explicit choice (e.g. switching back to Original).
        try {
          refreshed = await widget.gateway.loadOriginal(item);
        } catch (_) {
          // Success remains success; require a new preparation before another
          // write if the refreshed authoritative proof cannot be read.
        }
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _status = result.status;
        if (result.status == ProductCutoutPublishStatus.published) {
          _original = refreshed;
          _publishedSelectionProof = null;
          _publishedImage = null;
          if (refreshed == null || !_sameSource(original, refreshed)) {
            _candidate = _readyPhoto = null;
            _choice = _Photo.original;
            if (refreshed != null)
              _status = ProductCutoutPublishStatus.staleSource;
          } else {
            // Repeated clicks on the confirmed choice are not a new logical
            // publication. A changed choice/proof remains explicitly writable.
            _publishedSelectionProof = refreshed.sourceGeneration;
            _publishedImage = selected;
            if (_publishedDetailProof == original.sourceGeneration) {
              _publishedDetailProof = refreshed.sourceGeneration;
            }
          }
        } else if (result.status == ProductCutoutPublishStatus.staleSource) {
          _original = null;
          _candidate = _readyPhoto = _publishedImage = null;
          _publishedSelectionProof = null;
          _choice = _Photo.original;
        }
        if (result.status != ProductCutoutPublishStatus.uncertain)
          _requestId = null;
      });
    } catch (_) {
      if (mounted && generation == _generation)
        setState(() => _status = ProductCutoutPublishStatus.uncertain);
    } finally {
      if (mounted && generation == _generation) setState(() => _saving = false);
    }
  }

  Future<void> _prepareDetailOriginal() async {
    final original = _original;
    if (original == null ||
        _importing ||
        _saving ||
        _loadingOriginal ||
        _processing ||
        _status == ProductCutoutPublishStatus.uncertain ||
        _publishedDetailProof == original.sourceGeneration)
      return;
    final generation = _generation;
    _detailRequestId ??= RandomImageIdGenerator().newImageId();
    setState(() {
      _saving = _publishingDetail = true;
      _detailStatus = null;
    });
    try {
      final result = await widget.gateway.prepareDetailOriginal(
        item: widget.item,
        original: original,
        requestId: _detailRequestId!,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _detailStatus = result.status;
        if (result.status == ProductCutoutPublishStatus.published) {
          _publishedDetailProof = original.sourceGeneration;
        }
        if (result.status != ProductCutoutPublishStatus.uncertain)
          _detailRequestId = null;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _detailStatus = ProductCutoutPublishStatus.uncertain);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _saving = _publishingDetail = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.item.imagePath == null) {
      if (!_canPick) return const SizedBox.shrink();
      return Text(
        _t(
          'Save the original meal photo first to choose a separate website photo.',
          'احفظ صورة الوجبة الأصلية أولًا، ثم اختر صورة مستقلة للموقع.',
          'שמרו תחילה את תמונת המקור של המנה כדי לבחור תמונה נפרדת לאתר.',
        ),
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    final original = _original, candidate = _candidate;
    final candidateLabel = candidate?.isEdited == true
        ? _t('Edited cutout', 'القص المعدّل', 'החיתוך הערוך')
        : _t('Remove background', 'إزالة الخلفية', 'הסרת רקע');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _t(
                'Storefront product photo',
                'صورة المنتج في المتجر',
                'תמונת מוצר בחנות',
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _photoOverview(),
            const SizedBox(height: 10),
            if (_canPick) ...[
              Text(
                _t(
                  'Use a separate photo on the website menu and in the cart. The original and device photos stay unchanged.',
                  'اختر صورة خاصة بمنيو الموقع والسلة. تبقى الصورة الأصلية وصور أجهزة المطعم كما هي.',
                  'בחרו תמונה נפרדת לתפריט באתר ולסל. תמונת המקור והתמונות במכשירי העסק יישארו כפי שהן.',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    key: const Key('product-photo-pick'),
                    onPressed: _locked ? null : _pickReadyPhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _readyPhoto == null
                          ? _t(
                              'Choose a website photo',
                              'اختيار صورة جاهزة للموقع',
                              'בחירת תמונה מוכנה לאתר',
                            )
                          : _t(
                              'Choose a different photo',
                              'اختيار صورة جاهزة أخرى',
                              'בחירת תמונה אחרת לאתר',
                            ),
                    ),
                  ),
                  if (_readyPhoto != null &&
                      !identical(_readyPhoto, _publishedImage))
                    TextButton.icon(
                      key: const Key('product-photo-discard'),
                      onPressed: _locked ? null : _discardReadyPhoto,
                      icon: const Icon(Icons.undo_outlined),
                      label: Text(
                        _t(
                          'Discard new photo',
                          'إلغاء اختيار الصورة الجديدة',
                          'ביטול התמונה החדשה',
                        ),
                      ),
                    ),
                  if (original == null ||
                      (original.selectedDerivativeId != null &&
                          !original.selectedOriginal &&
                          !original.selectionStale &&
                          _readyPhoto == null &&
                          _candidate == null))
                    OutlinedButton.icon(
                      key: const Key('product-photo-review'),
                      onPressed: _locked
                          ? null
                          : () => _loadOriginal(reviewSelection: true),
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text(
                        _t(
                          'Review website photo',
                          'عرض صورة الموقع',
                          'הצגת תמונת האתר',
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _t(
                  'PNG, JPEG or WebP up to 5 MB. Transparent backgrounds are preserved.',
                  'PNG أو JPEG أو WebP حتى 5 ميغابايت. نحافظ على الخلفية الشفافة.',
                  'PNG, JPEG או WebP עד 5 מ״ב. רקע שקוף נשמר.',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (!_canPick || !widget.removalEnabled)
              Text(
                widget.removalEnabled
                    ? _t(
                        'Prepare opens a saved cutout or removes the background on this device. Use Edit cutout to refine it.',
                        'يفتح التحضير القص المحفوظ أو يزيل الخلفية على جهازك. اضغط «عدّل القص» لتنقيح الحواف.',
                        'ההכנה פותחת חיתוך שמור או מסירה את הרקע במכשיר. ניתן לערוך את החיתוך.',
                      )
                    : _t(
                        'Optional background removal is unavailable in this build. You can still publish Original.',
                        'إزالة الخلفية غير متاحة في هذا الإصدار. بإمكانك نشر الأصل.',
                        'הסרת רקע אינה זמינה בגרסה זו. אפשר לפרסם את המקור.',
                      ),
              ),
            const SizedBox(height: 12),
            if (original != null) ...[
              // The original can itself be the published selection. A missing
              // alternate preview alone does not prove that loading failed.
              if (_canPick &&
                  original.selectedDerivativeId != null &&
                  !original.selectedOriginal &&
                  !original.selectionStale &&
                  _readyPhoto == null &&
                  candidate == null &&
                  _error == null &&
                  _status == null)
                Text(
                  _t(
                    'Only the original is available for preview right now.',
                    'المتاح للمعاينة حاليًا هو الصورة الأصلية فقط.',
                    'כרגע רק תמונת המקור זמינה לתצוגה מקדימה.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (_readyPhoto case final ready?)
                _photoOptions(original, candidate, ready)
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _preview(_t('Original', 'الأصل', 'מקור'), original.bytes),
                    if (candidate != null)
                      _preview(candidateLabel, candidate.bytes),
                  ],
                ),
              if (candidate?.alreadyTransparent == true &&
                  _choice != _Photo.ready)
                Text(
                  _t(
                    'This image already has transparency; no segmentation was run.',
                    'هذه الصورة شفافة بالفعل؛ لم تُجرَ عملية فصل.',
                    'לתמונה כבר יש שקיפות; לא בוצע פילוח.',
                  ),
                ),
              if (candidate != null &&
                  widget.removalEnabled &&
                  _choice != _Photo.ready)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    key: const Key('product-cutout-edit'),
                    onPressed: _locked ? null : _editCutout,
                    icon: const Icon(Icons.brush_outlined),
                    label: Text(_t('Edit cutout', 'عدّل القص', 'עריכת החיתוך')),
                  ),
                ),
              if (_readyPhoto == null)
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(_t('Original', 'الأصل', 'מקור')),
                    ),
                    ButtonSegment(
                      value: true,
                      enabled:
                          widget.removalEnabled &&
                          candidate != null &&
                          !candidate.alreadyTransparent,
                      label: Text(candidateLabel),
                    ),
                  ],
                  selected: {_choice == _Photo.cutout},
                  onSelectionChanged: _locked
                      ? null
                      : (values) => _select(
                          values.first ? _Photo.cutout : _Photo.original,
                        ),
                ),
              if (candidate?.isEdited == true &&
                  _choice == _Photo.cutout &&
                  !_alreadyPublished)
                Text(
                  _t(
                    'To show this cutout on the menu, publish the selected photo.',
                    'لعرض هذا القص في المنيو، اضغط «نشر الصورة المختارة».',
                    'כדי להציג את החיתוך בתפריט, פרסמו את התמונה הנבחרת.',
                  ),
                ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _t(
                    'Check edges on dark background',
                    'فحص الحواف على خلفية داكنة',
                    'בדיקת קצוות על רקע כהה',
                  ),
                ),
                value: _dark,
                onChanged: (value) => setState(() => _dark = value),
              ),
            ],
            if (_loadingOriginal || _processing || _saving || _importing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              Text(
                _saving && _publishingDetail
                    ? _t(
                        'Publishing Original for details…',
                        'جارٍ نشر الأصل للتفاصيل…',
                        'מפרסם מקור לפרטי המוצר…',
                      )
                    : _saving
                    ? _t(
                        'Publishing selection…',
                        'جارٍ نشر الاختيار…',
                        'מפרסם את הבחירה…',
                      )
                    : _stage == 'choosing-photo'
                    ? _t(
                        'Waiting for a photo…',
                        'بانتظار اختيار صورة…',
                        'ממתין לבחירת תמונה…',
                      )
                    : _loadingOriginal || _stage == 'loading-original'
                    ? _t(
                        'Loading Original photo…',
                        'تحميل الصورة الأصلية…',
                        'טוען את התמונה המקורית…',
                      )
                    : _stage == 'editing'
                    ? _t('Editing cutout…', 'جارٍ تعديل القص…', 'עריכת החיתוך…')
                    : _stage == 'loading'
                    ? _t(
                        'Loading local processor (first use: about 188 MB)…',
                        'تحميل المعالج المحلي (أول استخدام: نحو 188 ميغابايت)…',
                        'טוען מעבד מקומי (שימוש ראשון: כ־188 MB)…',
                      )
                    : _t(
                        'Preparing preview on this device…',
                        'تحضير المعاينة على هذا الجهاز…',
                        'מכין תצוגה במכשיר זה…',
                      ),
              ),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_status != null)
              Text(switch (_status!) {
                ProductCutoutPublishStatus.published => _t(
                  'Selection published.',
                  'تم نشر الاختيار.',
                  'הבחירה פורסמה.',
                ),
                ProductCutoutPublishStatus.uncertain => _t(
                  'Publication is not confirmed. Retry safely with the same selection.',
                  'لم يتأكد النشر. أعد المحاولة بأمان بنفس الاختيار.',
                  'הפרסום לא אושר. נסו שוב בבטחה עם אותה בחירה.',
                ),
                ProductCutoutPublishStatus.staleSource => _t(
                  'The original changed. Prepare a new preview.',
                  'تغيرت الصورة الأصلية. حضّر معاينة جديدة.',
                  'המקור השתנה. הכינו תצוגה חדשה.',
                ),
                _ => _t(
                  'Nothing was published. Check access and retry.',
                  'لم يُنشر شيء. تحقق من الصلاحيات وأعد المحاولة.',
                  'דבר לא פורסם. בדקו הרשאות ונסו שוב.',
                ),
              }),
            const SizedBox(height: 12),
            if (original != null && _readyPhoto != null) ...[
              if (_choice == _Photo.ready &&
                  !_alreadyPublished &&
                  _status == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _t(
                      'Preview only. Publish the selected photo to update the website.',
                      'هذه معاينة فقط. اضغط «نشر الصورة المختارة» لتحديث الموقع.',
                      'זו תצוגה מקדימה. פרסמו את התמונה שבחרתם כדי לעדכן את האתר.',
                    ),
                  ),
                ),
              _publishButton(),
              const SizedBox(height: 12),
              const Divider(),
            ],
            if (original != null) ...[
              Text(
                _t(
                  'If you publish Original for product details, it takes priority there. The menu and cart keep the selected photo.',
                  'إذا نشرت الأصل للتفاصيل، يظهر في نافذة تخصيص الوجبة حتى عند تغيير صورة المنيو والسلة.',
                  'אם פרסמתם את המקור לפרטי המוצר, הוא יופיע שם גם לאחר החלפת התמונה בתפריט ובסל.',
                ),
              ),
              if (_detailStatus != null)
                Text(switch (_detailStatus!) {
                  ProductCutoutPublishStatus.published => _t(
                    'Original for details published.',
                    'تم نشر الأصل للتفاصيل.',
                    'המקור לפרטי המוצר פורסם.',
                  ),
                  ProductCutoutPublishStatus.uncertain => _t(
                    'Detail publication is unconfirmed. Retry the same action.',
                    'نشر صورة التفاصيل غير مؤكد. أعد المحاولة بنفس الإجراء.',
                    'פרסום התמונה לפרטים לא אושר. נסו שוב את אותה פעולה.',
                  ),
                  ProductCutoutPublishStatus.staleSource => _t(
                    'The source or selection changed. Load Original again.',
                    'تغير الأصل أو الاختيار. حمّل الأصل مجددًا.',
                    'המקור או הבחירה השתנו. טענו את המקור שוב.',
                  ),
                  _ => _t(
                    'Detail publication failed. Selection was not changed.',
                    'تعذر نشر صورة التفاصيل. لم يتغير الاختيار.',
                    'פרסום תמונת הפרטים נכשל. הבחירה לא השתנתה.',
                  ),
                }),
              OutlinedButton(
                key: const Key('product-detail-publish-original'),
                onPressed:
                    _importing ||
                        _saving ||
                        _loadingOriginal ||
                        _processing ||
                        _status == ProductCutoutPublishStatus.uncertain ||
                        _publishedDetailProof == original.sourceGeneration
                    ? null
                    : _prepareDetailOriginal,
                child: Text(
                  _t(
                    'Publish Original for details',
                    'نشر الأصل للتفاصيل',
                    'פרסום מקור לפרטי המוצר',
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('product-cutout-load-original'),
                  onPressed: _locked ? null : _loadOriginal,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(
                    _t(
                      'Load Original photo',
                      'تحميل الصورة الأصلية',
                      'טעינת התמונה המקורית',
                    ),
                  ),
                ),
                if (widget.removalEnabled)
                  OutlinedButton.icon(
                    key: const Key('product-cutout-prepare'),
                    onPressed: _locked ? null : _prepare,
                    icon: const Icon(Icons.auto_fix_high),
                    label: Text(
                      _t(
                        candidate == null
                            ? 'Prepare background removal'
                            : 'Review prepared background removal',
                        candidate == null
                            ? 'تحضير إزالة الخلفية'
                            : 'مراجعة إزالة الخلفية المحضّرة',
                        candidate == null
                            ? 'הכנת הסרת רקע'
                            : 'בדיקת הסרת הרקע המוכנה',
                      ),
                    ),
                  ),
                if (_loadingOriginal || _processing || _importing)
                  TextButton(
                    key: const Key('product-cutout-cancel'),
                    onPressed: () => setState(_cancel),
                    child: Text(
                      _t('Cancel processing', 'إلغاء المعالجة', 'ביטול עיבוד'),
                    ),
                  ),
                if (original != null && _readyPhoto == null) _publishButton(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Review is explicit: opening an item should not download private images
  /// or load the cutout processor. Only show a thumbnail for a proven source,
  /// never a local draft, a derivative ID by itself or a failed publication.
  Widget _photoOverview() {
    final theme = Theme.of(context);
    final original = _original;
    final known =
        original != null &&
        _publishedSelectionProof == original.sourceGeneration &&
        _status != ProductCutoutPublishStatus.uncertain;
    final detailKnown =
        original != null &&
        _publishedDetailProof == original.sourceGeneration &&
        _detailStatus != ProductCutoutPublishStatus.uncertain;
    final selected = _publishedImage;
    final menu = switch ((known, selected)) {
      (true, null) => _t(
        'Original selected',
        'الأصل هو المختار',
        'תמונת המקור נבחרה',
      ),
      (true, final photo?) =>
        isReadyProductPhoto(photo.bytes)
            ? _t(
                'Website photo selected',
                'صورة خاصة بالموقع',
                'תמונה ייעודית לאתר',
              )
            : _t('Cutout selected', 'القص هو المختار', 'חיתוך נבחר'),
      _ when original?.selectionStale == true => _t(
        'Republish after replacement',
        'أعد النشر بعد الاستبدال',
        'נדרש פרסום מחדש לאחר ההחלפה',
      ),
      _ when _status == ProductCutoutPublishStatus.uncertain => _t(
        'Publication unconfirmed',
        'النشر غير مؤكد',
        'הפרסום לא אושר',
      ),
      _ when original != null && original.selectedDerivativeId == null => _t(
        'No separate selection',
        'لا يوجد اختيار خاص',
        'אין בחירה נפרדת',
      ),
      _ => _t('Review to check', 'اعرض الصورة للتحقق', 'פתחו לבדיקה'),
    };
    Widget place(
      String key,
      String title,
      String status,
      IconData icon,
      Uint8List? bytes,
    ) {
      return Row(
        key: ValueKey('product-photo-summary-$key'),
        children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              color: theme.colorScheme.surfaceContainerHighest,
            ),
            child: bytes == null
                ? Icon(
                    icon,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  )
                : Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => Icon(icon, size: 20),
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelLarge),
                Text(
                  status,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final cells = [
      place(
        'devices',
        _t('POS and kiosk', 'الكاشير والكيوسك', 'קופה וקיוסק'),
        _t('Saved original', 'الأصل المحفوظ', 'המקור השמור'),
        Icons.point_of_sale_outlined,
        original?.bytes,
      ),
      place(
        'menu',
        _t('Website menu and cart', 'منيو الموقع والسلة', 'תפריט האתר והסל'),
        menu,
        Icons.shopping_bag_outlined,
        known ? selected?.bytes ?? original.bytes : null,
      ),
      place(
        'details',
        _t('Item details', 'تفاصيل الوجبة', 'פרטי המנה'),
        detailKnown
            ? _t('Original published', 'الأصل منشور', 'המקור פורסם')
            : _t(
                'Published original, then menu photo',
                'الأصل إن نُشر، وإلا صورة المنيو',
                'המקור אם פורסם, אחרת תמונת התפריט',
              ),
        Icons.photo_outlined,
        detailKnown ? original.bytes : null,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 550;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cell in cells)
              SizedBox(
                width: wide
                    ? (constraints.maxWidth - 16) / 3
                    : constraints.maxWidth,
                child: cell,
              ),
          ],
        );
      },
    );
  }

  Widget _publishButton() => FilledButton(
    key: const Key('product-cutout-publish'),
    onPressed:
        _importing ||
            _loadingOriginal ||
            _processing ||
            _saving ||
            _detailStatus == ProductCutoutPublishStatus.uncertain ||
            _alreadyPublished
        ? null
        : _publish,
    child: Text(
      _t(
        'Publish selected photo',
        'نشر الصورة المختارة',
        'פרסום התמונה הנבחרת',
      ),
    ),
  );

  Widget _photoOptions(
    ProductCutoutOriginal original,
    ProductCutoutCandidate? cutout,
    ProductCutoutCandidate ready,
  ) {
    final choices = <_Photo, (String, Uint8List)>{
      _Photo.original: (_t('Original', 'الأصل', 'מקור'), original.bytes),
      if (cutout != null && !cutout.alreadyTransparent && widget.removalEnabled)
        _Photo.cutout: (_t('Cutout', 'القص', 'חיתוך'), cutout.bytes),
      _Photo.ready: (
        _t('Website photo', 'صورة الموقع', 'תמונת האתר'),
        ready.bytes,
      ),
    };
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, size) {
        final columns = size.maxWidth >= choices.length * 148
            ? choices.length
            : 2;
        final width = ((size.maxWidth - 10 * (columns - 1)) / columns).clamp(
          0.0,
          260.0,
        );
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final entry in choices.entries)
              SizedBox(
                width: width,
                child: Semantics(
                  selected: _choice == entry.key,
                  button: true,
                  child: Material(
                    clipBehavior: Clip.antiAlias,
                    color: _choice == entry.key
                        ? colors.secondaryContainer
                        : colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: _choice == entry.key
                            ? colors.primary
                            : colors.outlineVariant,
                        width: _choice == entry.key ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      key: ValueKey('product-photo-${entry.key.name}'),
                      onTap: _locked ? null : () => _select(entry.key),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: ColoredBox(
                                color: _dark
                                    ? const Color(0xff171717)
                                    : const Color(0xfffafafa),
                                child: SizedBox(
                                  width: double.infinity,
                                  height: width * 0.74,
                                  child: Image.memory(
                                    entry.value.$2,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) =>
                                        const Icon(Icons.broken_image_outlined),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _choice == entry.key
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                  color: _choice == entry.key
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    entry.value.$1,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: _choice == entry.key
                                          ? colors.onSecondaryContainer
                                          : colors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _preview(String label, Uint8List bytes) => SizedBox(
    width: 230,
    child: Column(
      children: [
        Text(label),
        const SizedBox(height: 4),
        Container(
          color: _dark ? const Color(0xff171717) : const Color(0xfffafafa),
          child: Image.memory(
            bytes,
            width: 230,
            height: 230,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox(
              width: 230,
              height: 230,
              child: Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      ],
    ),
  );
}
