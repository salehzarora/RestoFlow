import 'dart:js_interop';
import 'dart:typed_data';
import 'product_cutout_processor.dart';

@JS('bizbotProductCutout.process')
external JSPromise<_Result> _process(
  JSUint8Array bytes,
  JSString mimeType,
  JSFunction progress,
  JSString owner,
);
@JS('bizbotProductCutout.cancel')
external void _cancel(JSString owner);
@JS('bizbotEditProductCutout')
external JSPromise<JSUint8Array?> _edit(
  JSUint8Array original,
  JSUint8Array candidate,
  JSString languageCode,
  JSString owner,
);

extension type _Result(JSObject _) implements JSObject {
  external JSUint8Array get bytes;
  external JSString get mimeType;
  external JSNumber get width;
  external JSNumber get height;
  external JSBoolean get alreadyTransparent;
}

ProductCutoutProcessor createProcessor() => _BrowserProcessor();

class _BrowserProcessor implements ProductCutoutProcessor {
  late final String _owner = 'product-cutout-${identityHashCode(this)}';
  @override
  Future<ProductCutoutCandidate> process(
    Uint8List bytes,
    String mimeType, {
    void Function(String stage)? onProgress,
  }) async {
    final result = await _process(
      bytes.toJS,
      mimeType.toJS,
      ((JSString stage) => onProgress?.call(stage.toDart)).toJS,
      _owner.toJS,
    ).toDart;
    return ProductCutoutCandidate(
      bytes: result.bytes.toDart,
      mimeType: result.mimeType.toDart,
      width: result.width.toDartInt,
      height: result.height.toDartInt,
      alreadyTransparent: result.alreadyTransparent.toDart,
    );
  }

  @override
  Future<ProductCutoutCandidate?> edit(
    Uint8List original,
    ProductCutoutCandidate candidate,
    String languageCode,
  ) async {
    final edited = await _edit(
      original.toJS,
      candidate.bytes.toJS,
      languageCode.toJS,
      _owner.toJS,
    ).toDart;
    if (edited == null) return null;
    return ProductCutoutCandidate(
      bytes: edited.toDart,
      mimeType: 'image/png',
      width: candidate.width,
      height: candidate.height,
      isEdited: true,
    );
  }

  @override
  void cancel() => _cancel(_owner.toJS);
}
