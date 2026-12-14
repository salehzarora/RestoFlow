import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:restoflow_domain/restoflow_domain.dart';

// Locally illustrated assets. One floor pixel per centimetre, independent of
// device density. Repeating them avoids allocating a full-room bitmap on POS.
Widget _asset(String name, {bool tile = false, bool flat = false}) =>
    Image.asset(
      'assets/floor_studio/$name.webp',
      package: 'restoflow_design_system',
      excludeFromSemantics: true,
      scale: 1,
      fit: tile ? BoxFit.none : BoxFit.fill,
      alignment: Alignment.topLeft,
      repeat: tile ? ImageRepeat.repeat : ImageRepeat.noRepeat,
      color: flat ? const Color(0x556b928f) : null,
      colorBlendMode: flat ? BlendMode.srcATop : null,
    );

/// The origin stays at the physical top left even in RTL. All overlays use
/// the same centimetre coordinates as the editor and device pickers.
class StudioGround extends StatelessWidget {
  const StudioGround({super.key, required this.plan});
  final StudioPlan plan;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.fill,
    child: SizedBox(
      width: plan.w.toDouble(),
      height: plan.h.toDouble(),
      child: ClipPath(
        clipper: _Outline(plan),
        child: CustomPaint(
          foregroundPainter: _Room(plan),
          child: ColoredBox(
            color: plan.depth3d
                ? const Color(0xffe2ded4)
                : const Color(0xfff3f7f7),
            child: plan.depth3d
                ? _asset('floor_${plan.floor}', tile: true)
                : const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

class _Outline extends CustomClipper<Path> {
  const _Outline(this.plan);
  final StudioPlan plan;
  @override
  Path getClip(Size size) => Path()
    ..addPolygon([
      for (final point in plan.points)
        Offset(point.x.toDouble(), point.y.toDouble()),
    ], true);

  @override
  bool shouldReclip(_Outline oldClipper) => oldClipper.plan != plan;
}

const _lightColors = [Color(0xfffff6cb), Color(0xffffbc5e), Color(0xffddf2ff)];

Paint _gradient(Rect rect, List<Color> colors, {bool horizontal = false}) =>
    Paint()
      ..shader = ui.Gradient.linear(
        horizontal ? rect.centerLeft : rect.topCenter,
        horizontal ? rect.centerRight : rect.bottomCenter,
        colors,
        [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
      );

Paint _stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..color = color;

class _Room extends CustomPainter {
  const _Room(this.plan);
  final StudioPlan plan;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _Outline(plan).getClip(size);
    void rim(double thickness, int color) =>
        canvas.drawPath(path, _stroke(Color(color), 2 * thickness));
    if (plan.depth3d) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(size.width * .35, size.height),
            const [Color(0x16fff6de), Color(0x00351c15), Color(0x18181413)],
            const [0, .54, 1],
          ),
      );
      canvas.drawPath(
        path.shift(const Offset(3, 7)),
        _stroke(const Color(0x7728170f), 22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
      rim(10, 0xff3c3531);
      rim(8, 0xff8c8376);
      rim(6.6, 0xff525458);
      rim(5.5, 0xffe3dbcc);
      rim(4.7, 0xffa59c8f);
      rim(3.3, 0xff877d71);
      rim(1.4, 0xff625e57);
    } else {
      final step = math.max(22.0, size.longestSide / 76);
      canvas.drawPoints(
        ui.PointMode.points,
        [
          for (double x = 12; x < size.width; x += step)
            for (double y = 12; y < size.height; y += step) Offset(x, y),
        ],
        Paint()
          ..color = const Color(0xffc6d7d6)
          ..strokeWidth = step * .1,
      );
      rim(6, 0xffa4bfbd);
      rim(4, 0xffc2d3d2);
    }
    for (final object in plan.objects) {
      if (object.parked || (!object.opening && object.k != 7)) continue;
      canvas.save();
      canvas.translate(object.x.toDouble(), object.y.toDouble());
      canvas.rotate(object.rot * math.pi / 2);
      if (object.k == 11) {
        canvas.scale(object.z / 100);
        _door(canvas);
      } else if (object.power > 0) {
        _light(canvas, object);
      }
      canvas.restore();
    }
    for (final wall in plan.walls) {
      final b = wall.bounds;
      final rect = Rect.fromLTRB(b.left, b.top, b.right, b.bottom);
      if (plan.depth3d) {
        canvas.drawRect(
          rect.shift(const Offset(3, 5)),
          Paint()
            ..color = const Color(0x77231914)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawRect(
          rect,
          _gradient(rect, const [
            Color(0xfff9efd8),
            Color(0xffb9aa94),
            Color(0xffad9e89),
            Color(0xff776a5b),
          ], horizontal: wall.v == 1),
        );
      } else {
        canvas.drawRect(rect, Paint()..color = const Color(0xffaac2bd));
      }
      canvas.drawRect(
        rect,
        _stroke(
          plan.depth3d ? const Color(0xff534a43) : const Color(0xff687d7a),
          1.8,
        ),
      );
    }
  }

  void _door(Canvas canvas) {
    final ink = _stroke(
      plan.depth3d ? const Color(0xad4e3428) : const Color(0xff58716e),
      1.7,
    );
    for (final x in [-53.0, 53.0]) {
      final hinge = Offset(x, 9);
      canvas.drawLine(hinge, Offset(x, 61), ink);
      const dash = math.pi / 40;
      for (var i = 0; i < 20; i += 2) {
        canvas.drawArc(
          Rect.fromCircle(center: hinge, radius: 52),
          (x < 0 ? 0 : math.pi / 2) + i * dash,
          dash,
          false,
          ink,
        );
      }
    }
  }

  void _light(Canvas canvas, StudioObject object) {
    final power = object.power / 100 * (plan.depth3d ? 1 : .62);
    Color ink(double opacity) =>
        _lightColors[object.tone].withValues(alpha: opacity * power);
    final angle = object.angle * math.pi / 180,
        reach = object.reach.toDouble(),
        z = object.z / 100;
    if (object.k == 7) {
      final offset = Offset(math.sin(angle) * reach * .54, 0);
      canvas.drawCircle(
        offset,
        reach,
        Paint()
          ..shader = ui.Gradient.radial(
            offset,
            reach,
            [ink(.95), ink(.67), ink(.26), ink(.05), ink(0)],
            const [0, .22, .52, .85, 1],
            TileMode.clamp,
            null,
            Offset.zero,
          ),
      );
      return;
    }

    // Project the window panes along the wall's inward normal. A ray that
    // leaves the room must not reappear across a cut-out or through a wall.
    final shear = math.tan(angle);
    canvas.skew(shear, 0);
    final half = 130 * z;
    final area = Rect.fromLTRB(-half - 24, 0, half + 24, reach);
    final cos = math.cos(object.rot * math.pi / 2).round(),
        sin = math.sin(object.rot * math.pi / 2).round();
    void block(StudioRect b) {
      Offset local(double x, double y) {
        x -= object.x;
        y -= object.y;
        final v = y * cos - x * sin;
        return Offset(x * cos + y * sin - v * shear, v);
      }

      final corners = [
        local(b.left, b.top),
        local(b.right, b.top),
        local(b.right, b.bottom),
        local(b.left, b.bottom),
      ];
      for (var i = 0; i < 4; i++) {
        final a = corners[i], b = corners[(i + 1) % 4];
        if (a.dx >= b.dx ||
            math.max(a.dy, b.dy) < 1 ||
            math.min(a.dy, b.dy) >= reach)
          continue;
        Offset cut(Offset p, Offset q) =>
            p.dy >= 1 ? p : Offset.lerp(p, q, (1 - p.dy) / (q.dy - p.dy))!;
        final start = cut(a, b), end = cut(b, a);
        if (start.dx >= area.right || end.dx <= area.left) continue;
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(area)
            ..addPolygon([
              start,
              end,
              Offset(end.dx, reach + 1),
              Offset(start.dx, reach + 1),
            ], true),
        );
      }
    }

    plan.cuts.forEach(block);
    for (final wall in plan.walls) {
      block(wall.bounds);
    }
    void beam(double left, double right, double spread, double intensity) {
      canvas.drawPath(
        Path()
          ..moveTo(left - spread, 6)
          ..lineTo(right + spread, 6)
          ..lineTo(right + 2 * spread, reach)
          ..lineTo(left - 2 * spread, reach)
          ..close(),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, reach),
            [ink(intensity), ink(.51 * intensity), ink(0)],
            const [0, .34, 1],
          ),
      );
    }

    beam(-half, half, 10, .25);
    for (final (a, b) in [
      (-half, -48 * z),
      (-42 * z, 42 * z),
      (48 * z, half),
    ]) {
      beam(a, b, 0, .66);
    }
  }

  @override
  bool shouldRepaint(_Room oldDelegate) => oldDelegate.plan != plan;
}

/// Decorative fixture. Placement, selection, occupancy and all gestures
/// belong to the surface hosting the plan.
class StudioObjectArt extends StatelessWidget {
  const StudioObjectArt({
    super.key,
    required this.object,
    required this.depth3d,
  });
  final StudioObject object;
  final bool depth3d;
  @override
  Widget build(BuildContext context) => RotatedBox(
    quarterTurns: object.rot,
    child: switch (object.k) {
      7 => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xff885127)),
          gradient: RadialGradient(
            colors: [
              const Color(0xfffffde5),
              object.power > 0
                  ? _lightColors[object.tone]
                  : const Color(0xffada89e),
              const Color(0xffaa682f),
            ],
            stops: const [0, .73, 1],
          ),
        ),
      ),
      14 => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xff155e59),
          border: Border.all(color: const Color(0xffcddcd3)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              object.label,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
      _ => _asset('fixture_${object.k}', flat: !depth3d),
    },
  );
}

const _surfaces = [
  0xefc38b,
  0x89583d,
  0xf8e6c5,
  0xb4733d,
  0xf2f6f9,
  0xcfdbd9,
  0xe9eaed,
  0x23242d,
  0xe9d8c1,
  0xbabbb6,
  0xeec174,
  0xb8c3cc,
];

Color _surface(StudioTable style) =>
    Color(0xff000000 | (style.tint == 0 ? _surfaces[style.m] : style.tint));

/// Foreground for the upright table number, hosted by the caller.
Color studioLabelColor(StudioTable style) =>
    _surface(style).computeLuminance() < .21
    ? const Color(0xfffff9f0)
    : const Color(0xff251b14);

/// Draws only the furniture. Status, the table name and the actual capacity
/// must come from live table data, not the optional visual plan.
class StudioTableArt extends StatelessWidget {
  const StudioTableArt({
    super.key,
    required this.style,
    required this.seats,
    required this.depth3d,
    required this.defaultChairColor,
  });
  final StudioTable style;
  final int seats;
  final bool depth3d;
  final Color defaultChairColor;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Furniture(style, seats.clamp(1, 12), depth3d, defaultChairColor),
    child: const SizedBox.expand(),
  );
}

Color _shade(Color color, double value) =>
    Color.lerp(color, value < 0 ? Colors.black : Colors.white, value.abs())!;

class _Furniture extends CustomPainter {
  _Furniture(this.style, this.count, this.depth, this.fallback);
  final StudioTable style;
  final int count;
  final bool depth;
  final Color fallback;
  late final Color cover = style.leather == 0
      ? fallback
      : Color(0xff000000 | style.leather);

  @override
  void paint(Canvas canvas, Size size) {
    final wide = style.a == 0 || style.a == 3 || style.a >= 5;
    final width = wide ? 224.0 : 180.0;
    final scale = math.min(
      (style.rot.isEven ? size.width : size.height) / width,
      (style.rot.isEven ? size.height : size.width) / 180,
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(style.rot * math.pi / 2);
    canvas.scale(scale);
    const pi = math.pi;
    final n = count;
    void seat(
      double x,
      double y,
      double angle, {
      double factor = 1,
      double bench = 0,
      double stool = 0,
    }) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.scale(factor);
      _chair(canvas, bench, stool);
      canvas.restore();
    }

    void row(int number, double y, double span, {bool stool = false}) {
      if (number == 0) return;
      final step = math.min(61.0, span / number);
      for (var i = 0; i < number; i++) {
        seat(
          (i - (number - 1) / 2) * step,
          y,
          y < 0 ? 0 : pi,
          factor: math.min(1, step / 44),
          stool: stool ? 18 : 0,
        );
      }
    }

    void top(double w, double h, double r, {bool oval = false}) => _top(
      canvas,
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      r,
      oval,
    );
    switch (style.a) {
      case 0: // Rectangular
        final ends = (n ~/ 6) * 2 + math.max(0, n % 6 - 4);
        final across = n - ends;
        row((across + 1) ~/ 2, -53, 128);
        row(across ~/ 2, 53, 128);
        for (final side in [-1, 1]) {
          final amount = (ends + (side < 0 ? 1 : 0)) ~/ 2;
          for (var j = 0; j < amount; j++) {
            seat(
              side * 86.0,
              (j - (amount - 1) / 2) * 40,
              side * pi / 2,
              factor: amount > 1 ? .86 : 1,
            );
          }
        }
        top(n <= 2 ? 105 : 152, 86, 15);
      case 1: // Round
      case 5: // Oval
        final oval = style.a == 5;
        final rx = oval ? 90.0 : 64.0, ry = oval ? 59.0 : 64.0;
        for (var i = 0; i < n; i++) {
          final a = pi * 2 * i / n, s = math.sin(a), c = math.cos(a);
          seat(
            rx * s,
            -ry * c,
            math.atan2(ry * s, rx * c),
            factor: math.min(.90, 7.7 / n),
          );
        }
        top(oval ? 158 : 111, oval ? 96 : 111, 0, oval: true);
      case 2: // Booth
        seat(0, -55, 0, bench: 170);
        seat(0, 55, pi, bench: 170);
        top(142, 82, 12);
      case 3: // Barrel stools
        seat(-80, 0, 0, stool: 28);
        if (n > 1) seat(80, 0, 0, stool: 28);
        if (n > 2) {
          row((n - 1) ~/ 2, -59, 93, stool: true);
          row((n - 2) ~/ 2, 59, 93, stool: true);
        }
        top(92, 102, 19);
      case 4: // Square
        for (var j = 0; j < 4; j++) {
          final amount = (n + 3 - j) ~/ 4;
          canvas.save();
          canvas.rotate([0.0, pi, -pi / 2, pi / 2][j]);
          for (var i = 0; i < amount; i++) {
            seat(
              (i - (amount - 1) / 2) * 84 / amount,
              -57,
              0,
              factor: math.min(.93, 1.88 / amount),
            );
          }
          canvas.restore();
        }
        top(92, 92, 10);
      case 6: // Family
        row((n + 1) ~/ 2, -47, 202);
        row(n ~/ 2, 47, 202);
        top(208, 70, 9);
      case 7: // Counter
        if (depth) {
          canvas.drawRRect(
            RRect.fromLTRBR(-90, 39, 90, 44, const Radius.circular(2)),
            _gradient(const Rect.fromLTRB(-90, 39, 90, 44), const [
              Color(0xffffd58b),
              Color(0xff845b28),
            ]),
          );
        }
        row(n, 51, 194, stool: true);
        top(208, 55, 8);
      case 8: // Corner
        seat(78, 18, pi / 2, bench: 106);
        seat(0, -55, 0, bench: 198);
        if (n >= 5) seat(-77, 6, -pi / 2, factor: .94);
        if (n >= 7) row(n >= 10 ? 2 : 1, 54, 110);
        top(128, 79, 15);
    }
    canvas.restore();
  }

  void _chair(Canvas c, double bench, double stool) {
    final kind = bench > 0
        ? 0
        : stool > 0
        ? 1
        : style.chair;
    final light = _shade(cover, .48),
        edge = _shade(cover, -.54),
        shade = _shade(cover, -.32);
    final shadow = Paint()
      ..color = const Color(0x66332314)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    void cushion(
      Rect rect,
      double radius,
      List<Color> colors, {
      bool horizontal = false,
    }) {
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
      c.drawRRect(
        shape,
        depth
            ? _gradient(rect, colors, horizontal: horizontal)
            : (Paint()..color = colors[1]),
      );
      c.drawRRect(shape, _stroke(edge, .8));
    }

    if (kind == 1) {
      final r = stool > 0 ? stool : 18.0;
      if (depth) {
        c.drawCircle(const Offset(0, 4), r, shadow);
        c.drawCircle(const Offset(0, 2), r, Paint()..color = edge);
      }
      final rect = Rect.fromCircle(center: Offset.zero, radius: r);
      cushion(rect, r, [light, cover, shade]);
      c.drawCircle(Offset.zero, r - 3.5, _stroke(const Color(0x88ffffff), .9));
      return;
    }
    final d = bench > 0
        ? bench / 2
        : kind == 2
        ? 17.0
        : 20.0;
    final base = RRect.fromLTRBR(-d, -17, d, 20, const Radius.circular(10));
    if (depth) c.drawRRect(base.shift(const Offset(0, 3)), shadow);
    c.drawRRect(base, Paint()..color = edge);
    if (kind == 2) {
      for (var i = 0; i < 4; i++) {
        cushion(Rect.fromLTWH(-16 + i * 8, -14, 7.6, 30), 2, [
          shade,
          cover,
          light,
        ]);
      }
      final back = Path()
        ..moveTo(-18, -11)
        ..quadraticBezierTo(0, -22, 18, -11);
      c.drawPath(back, _stroke(edge, 8)..strokeCap = StrokeCap.round);
      c.drawPath(back, _stroke(cover, 5)..strokeCap = StrokeCap.round);
      c.drawPath(back, _stroke(light, 1.5));
      return;
    }
    cushion(Rect.fromLTRB(-d, -19, d, 17), 10, [light, cover, shade]);
    final inset = kind == 3 ? 7.0 : 3.0;
    cushion(Rect.fromLTRB(-d + inset, -12, d - inset, 15), 7, [
      shade,
      cover,
      cover,
    ]);
    for (final x in [-d - 1, d - 7]) {
      if (kind == 3)
        cushion(Rect.fromLTWH(x, -14, 8, 29), 4, [
          cover,
          light,
          shade,
        ], horizontal: true);
    }
    cushion(Rect.fromLTRB(-d + 1, -21, d - 1, -10), 5, [light, cover, shade]);
    if (bench > 0) {
      final slots = (count + 1) ~/ 2;
      for (var j = 1; j < slots; j++) {
        final x = -d + j * bench / slots;
        c.drawLine(Offset(x, -18), Offset(x, 13), _stroke(shade, 1));
        c.drawLine(
          Offset(x + 1, -18),
          Offset(x + 1, 13),
          _stroke(const Color(0x55ffffff), 1),
        );
      }
    }
  }

  void _top(Canvas c, Rect rect, double radius, bool oval) {
    final path = Path();
    if (oval) {
      path.addOval(rect);
    } else {
      path.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    }
    final color = _surface(style);
    if (!depth) {
      c.drawPath(path, Paint()..color = color);
      c.drawPath(path, _stroke(cover, 2.5));
      return;
    }
    final dark = _shade(color, -.42);
    c.drawPath(
      path.shift(const Offset(1, 8)),
      Paint()
        ..color = const Color(0x7a23170f)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    c.drawPath(path.shift(const Offset(0, 6)), Paint()..color = dark);
    c.drawPath(
      path.shift(const Offset(0, 4.5)),
      _gradient(rect, [dark, _shade(color, -.25), dark], horizontal: true),
    );
    c.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          [_shade(color, .26), color, _shade(color, -.12)],
          const [0, .5, 1],
        ),
    );
    c.save();
    c.clipPath(path);
    _finish(c, rect);
    c.drawPath(path, _stroke(const Color(0x88ffffff), 6));
    c.restore();
    c.drawPath(path, _stroke(dark, 1.3));
  }

  // Stable object-space details, including seams and veining, so dragging
  // or changing a live table's status never randomises the material.
  void _finish(Canvas c, Rect rect) {
    final random = math.Random(77 + style.m);
    final unit = random.nextDouble;
    double x() => rect.left + unit() * rect.width;
    double y() => rect.top + unit() * rect.height;
    final m = style.m;
    if (m < 4 || m == 10) {
      final grain = Path();
      for (var i = 0; i < 30; i++) {
        final start = x(), v = y(), length = unit() * 100 + 20;
        grain.moveTo(start - 35, v);
        grain.quadraticBezierTo(
          start,
          v + unit() * 4 - 2,
          start + length - 35,
          v,
        );
      }
      c.drawPath(grain, _stroke(const Color(0x28743b16), .85));
      final spacing = m == 10 ? 9.0 : rect.height * .46;
      for (double v = spacing / 2; v < rect.bottom; v += spacing) {
        for (final l in [v, -v]) {
          c.drawLine(
            Offset(rect.left, l),
            Offset(rect.right, l),
            _stroke(const Color(0x3056321e), 1),
          );
          c.drawLine(
            Offset(rect.left, l + 1),
            Offset(rect.right, l + 1),
            _stroke(const Color(0x66fffffd), .7),
          );
        }
      }
    } else if (m == 6 || m == 7) {
      final vein = m == 6 ? const Color(0x66566971) : const Color(0x99ead7b4);
      for (var i = 0; i < 6; i++) {
        final start = x(), v = y();
        final path = Path()
          ..moveTo(rect.left, v)
          ..lineTo(start - 14, v + 9)
          ..lineTo(start + 9, v - 4)
          ..lineTo(rect.right, v - 25)
          ..moveTo(start - 14, v + 9)
          ..lineTo(start, v + 16)
          ..lineTo(start + 24, v + 11);
        c.drawPath(path, _stroke(vein, .8));
      }
    } else if (m == 8 || m == 9) {
      for (var i = 0; i < 65; i++) {
        final r = (m == 8 ? 2.4 : 1.1) * unit() + .4;
        c.drawOval(
          Rect.fromCenter(
            center: Offset(x(), y()),
            width: r * 2,
            height: r * 1.5,
          ),
          Paint()
            ..color = const [
              Color(0x77463933),
              Color(0x99fff5dd),
              Color(0x6672614a),
            ][i % 3],
        );
      }
    } else {
      c.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.bottomLeft,
            rect.topRight,
            const [
              Color(0x00829ca7),
              Color(0x22ffffff),
              Color(0x66ffffff),
              Color(0x11829ca7),
              Color(0x22ffffff),
            ],
            const [0, .27, .32, .38, 1],
          ),
      );
      if (m == 11) {
        for (var i = 0; i < 28; i++) {
          final v = y();
          c.drawLine(
            Offset(rect.left, v),
            Offset(rect.right, v),
            _stroke(const Color(0x33ffffff), .8),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Furniture oldDelegate) =>
      style != oldDelegate.style ||
      count != oldDelegate.count ||
      depth != oldDelegate.depth ||
      fallback != oldDelegate.fallback;
}
