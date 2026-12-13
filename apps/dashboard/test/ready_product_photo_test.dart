import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/storefront/ready_product_photo.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';

// Synthetic 3x2 fixtures. Top PNG row has opaque, clear and half-alpha pixels.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAYAAACddGYaAAAAGUlEQVR4nGP4z8Dwn+E/AwMDw/8GRjAHCgBtwAZ8Q4DHHAAAAABJRU5ErkJggg==';
const _invisible =
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAAC0lEQVR4nGNggAIAAAkAAftSuKkAAAAASUVORK5CYII=';
const _rotated =
    '/9j/4AAQSkZJRgABAQAAAQABAAD/4QAiRXhpZgAATU0AKgAAAAgAAQESAAMAAAABAAYAAAAAAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/wAALCAACAAMBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAAB//EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEAAD8Af3//2Q==';
const _vp8l = 'UklGRh4AAABXRUJQVlA4TBEAAAAvAkAAAAfQ//73v/+BiOh/AAA=';
const _vp8 = 'UklGRiQAAABXRUJQVlA4IBgAAAAwAQCdASoDAAIAAUAmJaQAA3AA/vz0AAA=';
const _vp8x =
    'UklGRnIAAABXRUJQVlA4WAoAAAAQAAAAAgAAAQAAQUxQSAcAAAAA/wCA////AFZQOCBEAAAAsAIAnQEqAwACAAFAJiWoAnRHAH6AZYB+gALdzJKCAP75QXB/e9qQrtRBEyzEWQ3/3lDbcF//+0s//7yhtuC/+c4AAAA=';

PickedMenuImage _file(Uint8List bytes, [String mime = 'image/png']) =>
    PickedMenuImage(bytes: bytes, mimeType: mime, fileName: 'private-name');

Future<ByteData> _readPixels(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  try {
    return (await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  } finally {
    frame.image.dispose();
    codec.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'normalization preserves alpha and pixels without changing the input',
    () async {
      final input = base64Decode(_png);
      expect(isReadyProductPhoto(input), isFalse);
      final result = await prepareReadyProductPhoto(_file(input));
      expect(input, base64Decode(_png));
      expect(result.mimeType, 'image/png');
      expect((result.width, result.height), (3, 2));
      expect(result.alreadyTransparent, isTrue);
      expect(isReadyProductPhoto(result.bytes), isTrue);
      final pixels = await _readPixels(result.bytes);
      expect(pixels.getUint32(0), 0xff0000ff);
      expect(pixels.getUint8(7), 0);
      expect(pixels.getUint8(11), 128);
      expect(isReadyProductPhoto(Uint8List(0)), isFalse);
      // A matching payload without the exact CRC is not our private marker.
      final changed = Uint8List.fromList(result.bytes);
      changed[64] ^= 1;
      expect(isReadyProductPhoto(changed), isFalse);
      final repeated = await prepareReadyProductPhoto(_file(result.bytes));
      expect(repeated.bytes, result.bytes);
    },
  );

  test(
    'JPEG orientation becomes pixels and identifying EXIF is removed',
    () async {
      final photo = await prepareReadyProductPhoto(
        _file(base64Decode(_rotated), 'image/jpeg'),
      );
      expect((photo.width, photo.height), (2, 3));
      expect(photo.alreadyTransparent, isFalse);
      expect(latin1.decode(photo.bytes), isNot(contains('Exif')));
      expect(latin1.decode(photo.bytes), isNot(contains('private-name')));
      expect(isReadyProductPhoto(photo.bytes), isTrue);
    },
  );

  test('lossless, lossy and transparent static WebP become PNG', () async {
    for (final source in [_vp8l, _vp8, _vp8x]) {
      final photo = await prepareReadyProductPhoto(
        _file(base64Decode(source), 'image/webp'),
      );
      expect((photo.width, photo.height), (3, 2));
      expect(photo.mimeType, 'image/png');
      expect(photo.alreadyTransparent, source == _vp8x);
    }
  });

  test('large rectangular images keep their full ratio inside w960', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xff118855), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final source = await picture.toImage(1200, 600);
    final bytes = await source.toByteData(format: ui.ImageByteFormat.png);
    source.dispose();
    picture.dispose();
    final photo = await prepareReadyProductPhoto(
      _file(Uint8List.sublistView(bytes!)),
    );
    expect((photo.width, photo.height), (960, 480));
    expect(photo.alreadyTransparent, isFalse);
  });

  test(
    'size, pixel count, side, ratio and visibility limits are enforced',
    () async {
      Uint8List header(int width, int height) {
        final raw = base64Decode(_png);
        ByteData.sublistView(raw)
          ..setUint32(16, width)
          ..setUint32(20, height);
        return raw;
      }

      for (final bytes in [
        Uint8List(0),
        Uint8List(kMaxMenuImageBytes + 1),
        base64Decode(_invisible),
        header(8193, 1025),
        header(4096, 4096),
        header(1, 9),
        header(0, 0),
      ]) {
        await expectLater(
          prepareReadyProductPhoto(_file(bytes)),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'refuses MIME mismatches, animated containers and corrupt images',
    () async {
      final animated = base64Decode(_vp8x)..[20] = 0x12;
      final apng = base64Decode(_png)..setRange(37, 41, 'acTL'.codeUnits);
      for (final file in [
        _file(base64Decode(_png), 'image/jpeg'),
        _file(base64Decode(_png), 'image/svg+xml'),
        _file(base64Decode(_rotated)),
        _file(base64Decode(_vp8), 'image/jpeg'),
        _file(animated, 'image/webp'),
        _file(apng),
        _file(base64Decode(_png).sublist(0, 39)),
        _file(Uint8List(15), 'image/webp'),
      ]) {
        await expectLater(
          prepareReadyProductPhoto(file),
          throwsFormatException,
        );
      }
    },
  );
}
