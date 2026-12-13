import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';

import 'product_cutout_processor.dart';

// Fixed PNG tEXt chunk: length, type, keyword/value and CRC32 0x26eb4752.
// Only the private, re-encoded PNG carries this hint. The media publisher
// strips ancillary chunks. It never grants authority to publish a photo.
const _marker = '\x00\x00\x00\x14tEXtbizbot\x00site-photo-v1\x26\xeb\x47\x52';
const _afterHeader = 33;
const _longSide = 960; // The largest Storefront product variant.

Never _invalid() => throw const FormatException('Invalid website photo');

bool _pngHeader(ByteData data) =>
    data.lengthInBytes >= _afterHeader &&
    data.getUint32(0) == 0x89504e47 &&
    data.getUint32(4) == 0x0d0a1a0a &&
    data.getUint32(8) == 13 &&
    data.getUint32(12) == 0x49484452;

/// A ready photo can have a completely different angle from the original.
/// Do not use it as the original's editable foreground mask on reopen.
bool isReadyProductPhoto(Uint8List png) {
  if (png.length < _afterHeader + _marker.length + 24 ||
      !_pngHeader(ByteData.sublistView(png)))
    return false;
  for (var i = 0; i < _marker.length; i++) {
    if (png[_afterHeader + i] != _marker.codeUnitAt(i)) return false;
  }
  return true;
}

// c4 input limits. Flutter Web can decode a full frame before reporting its
// dimensions, so inspect the encoded header first, then check the frame too.
void _dimensions(int w, int h) {
  if (w < 1 ||
      h < 1 ||
      w > 8192 ||
      h > 8192 ||
      w * h > 8388608 ||
      w > h * 8 ||
      h > w * 8)
    _invalid();
}

void _png(ByteData data) {
  if (!_pngHeader(data)) _invalid();
  _dimensions(data.getUint32(16), data.getUint32(20));
  var offset = _afterHeader;
  var pixels = false;
  while (offset + 12 <= data.lengthInBytes) {
    final size = data.getUint32(offset);
    final type = data.getUint32(offset + 4);
    offset += size + 12;
    if (offset > data.lengthInBytes) _invalid();
    switch (type) {
      case 0x6163544c: // acTL
      case 0x6663544c: // fcTL
      case 0x66644154: // fdAT
      case 0x49484452: // repeated IHDR
        _invalid();
      case 0x49444154: // IDAT
        pixels = true;
      case 0x49454e44: // IEND
        if (!pixels || size != 0 || offset != data.lengthInBytes) _invalid();
        return;
    }
  }
  _invalid();
}

void _jpeg(ByteData data) {
  if (data.getUint16(0) != 0xffd8 ||
      data.getUint16(data.lengthInBytes - 2) != 0xffd9)
    _invalid();
  var i = 2;
  while (i + 4 <= data.lengthInBytes && data.getUint8(i++) == 0xff) {
    while (data.getUint8(i) == 0xff) {
      i++;
    }
    final marker = data.getUint8(i++);
    final size = data.getUint16(i);
    if (size < 2 || i + size > data.lengthInBytes || marker == 0xda) _invalid();
    if (marker == 0xc0 || marker == 0xc1 || marker == 0xc2) {
      if (size < 8) _invalid();
      _dimensions(data.getUint16(i + 5), data.getUint16(i + 3));
      return;
    }
    i += size;
  }
  _invalid();
}

void _webp(ByteData data) {
  if (data.getUint32(0) != 0x52494646 || // RIFF
      data.getUint32(8) != 0x57454250 || // WEBP
      data.getUint32(4, Endian.little) + 8 != data.lengthInBytes)
    _invalid();
  var offset = 12;
  var pixels = false;
  while (offset + 8 <= data.lengthInBytes) {
    final type = data.getUint32(offset);
    final size = data.getUint32(offset + 4, Endian.little);
    final i = offset + 8;
    offset = i + size + size % 2;
    if (offset > data.lengthInBytes) _invalid();
    switch (type) {
      case 0x414e494d: // ANIM
      case 0x414e4d46: // ANMF
        _invalid();
      case 0x56503858: // VP8X
        if (i != 20 || size != 10 || data.getUint8(i) & 2 != 0) _invalid();
        int side(int start) =>
            1 +
            data.getUint16(start, Endian.little) +
            (data.getUint8(start + 2) << 16);
        _dimensions(side(i + 4), side(i + 7));
      case 0x56503820: // VP8
        if (pixels || size < 10) _invalid();
        _dimensions(
          data.getUint16(i + 6, Endian.little) & 0x3fff,
          data.getUint16(i + 8, Endian.little) & 0x3fff,
        );
        pixels = true;
      case 0x5650384c: // VP8L
        if (pixels || size < 5 || data.getUint8(i) != 0x2f) _invalid();
        final packed = data.getUint32(i + 1, Endian.little);
        _dimensions(1 + (packed & 0x3fff), 1 + ((packed >> 14) & 0x3fff));
        pixels = true;
    }
  }
  if (!pixels || offset != data.lengthInBytes) _invalid();
}

Future<ui.Image> _resize(ui.Image input) async {
  final scale = _longSide / math.max(input.width, input.height);
  final w = (input.width * scale).round(), h = (input.height * scale).round();
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    input,
    ui.Rect.fromLTWH(0, 0, input.width.toDouble(), input.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(w, h);
  } finally {
    picture.dispose();
  }
}

/// Normalize locally, keeping the decoder's oriented pixels and alpha. The
/// original picked file, its file name and its EXIF data are never uploaded.
/// Throws [FormatException] if the file cannot safely produce a static PNG.
Future<ProductCutoutCandidate> prepareReadyProductPhoto(
  PickedMenuImage picked,
) async {
  final bytes = picked.bytes;
  if (!isWithinMenuImageSizeLimit(bytes.length) || bytes.length < 12)
    _invalid();
  ui.Codec? codec;
  ui.Image? decoded, resized;
  try {
    final data = ByteData.sublistView(bytes);
    switch (picked.mimeType.trim().toLowerCase()) {
      case 'image/png':
        _png(data);
      case 'image/jpeg':
        _jpeg(data);
      case 'image/webp':
        _webp(data);
      default:
        _invalid();
    }
    codec = await ui.instantiateImageCodec(bytes);
    if (codec.frameCount != 1) _invalid();
    decoded = (await codec.getNextFrame()).image;
    _dimensions(decoded.width, decoded.height);
    if (math.max(decoded.width, decoded.height) > _longSide) {
      resized = await _resize(decoded);
    }
    final image = resized ?? decoded;
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) _invalid();
    var visible = false, transparent = false;
    for (var i = 3; i < rgba.lengthInBytes; i += 4) {
      final alpha = rgba.getUint8(i);
      if (alpha != 0) visible = true;
      if (alpha != 255) transparent = true;
      if (visible && transparent) break;
    }
    if (!visible) _invalid();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    if (png == null ||
        !_pngHeader(png) ||
        !isWithinMenuImageSizeLimit(png.lengthInBytes + _marker.length))
      _invalid();
    final raw = Uint8List.sublistView(png);
    final tagged = Uint8List(raw.length + _marker.length)
      ..setRange(0, _afterHeader, raw)
      ..setRange(_afterHeader, _afterHeader + _marker.length, _marker.codeUnits)
      ..setRange(
        _afterHeader + _marker.length,
        raw.length + _marker.length,
        raw,
        _afterHeader,
      );
    return ProductCutoutCandidate(
      bytes: tagged,
      mimeType: 'image/png',
      width: image.width,
      height: image.height,
      alreadyTransparent: transparent,
    );
  } on FormatException {
    rethrow;
  } catch (_) {
    _invalid();
  } finally {
    resized?.dispose();
    decoded?.dispose();
    codec?.dispose();
  }
}
