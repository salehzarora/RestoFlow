/// Physical centimetres, measured from the top left even in RTL.
/// Presentation data never supplies the table's live state, label or capacity.
library;

typedef StudioPoint = ({int x, int y});

final class StudioRect {
  const StudioRect(this.left, this.top, this.right, this.bottom);
  final double left, top, right, bottom;
  bool intersects(StudioRect b) =>
      left < b.right && top < b.bottom && right > b.left && bottom > b.top;
}

int _number(Map row, String key, int min, int max) {
  final v = row[key];
  if (v is! int || v < min || v > max) throw const FormatException();
  return v;
}

String _label(Map row) {
  final text = row['label'];
  if (text is! String ||
      text.runes.length > 12 ||
      text.contains(RegExp(r'[\x00-\x1f\x7f]')))
    throw const FormatException();
  return text;
}

final class StudioWall {
  const StudioWall({
    this.x = 0,
    this.y = 0,
    this.l = 200,
    this.t = 16,
    this.v = 0,
  });
  final int x;
  final int y;
  final int l;
  final int t;
  final int v;

  StudioWall copyWith({int? x, int? y, int? l, int? t, int? v}) => StudioWall(
    x: x ?? this.x,
    y: y ?? this.y,
    l: l ?? this.l,
    t: t ?? this.t,
    v: v ?? this.v,
  );

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'l': l, 't': t, 'v': v};
  static StudioWall _read(Map row) => StudioWall(
    x: _number(row, 'x', 0, 5000),
    y: _number(row, 'y', 0, 5000),
    l: _number(row, 'l', 30, 5000),
    t: _number(row, 't', 6, 40),
    v: _number(row, 'v', 0, 1),
  );
  StudioRect get bounds => v == 0
      ? StudioRect(x.toDouble(), y - t / 2, x + l.toDouble(), y + t / 2)
      : StudioRect(x - t / 2, y.toDouble(), x + t / 2, y + l.toDouble());
}

final class StudioObject {
  const StudioObject({
    this.k = 0,
    this.x = 0,
    this.y = 0,
    this.rot = 0,
    this.z = 100,
    this.power = 85,
    this.tone = 0,
    this.angle = 15,
    this.reach = 320,
    this.label = '',
  });
  final int k;
  final int x;
  final int y;
  final int rot;
  final int z;
  final int power;
  final int tone;
  final int angle;
  final int reach;
  final String label;

  StudioObject copyWith({
    int? k,
    int? x,
    int? y,
    int? rot,
    int? z,
    int? power,
    int? tone,
    int? angle,
    int? reach,
    String? label,
  }) => StudioObject(
    k: k ?? this.k,
    x: x ?? this.x,
    y: y ?? this.y,
    rot: rot ?? this.rot,
    z: z ?? this.z,
    power: power ?? this.power,
    tone: tone ?? this.tone,
    angle: angle ?? this.angle,
    reach: reach ?? this.reach,
    label: label ?? this.label,
  );
  bool get parked => x == 0 && y == 0;
  Map<String, dynamic> toJson() => {
    'k': k,
    'x': x,
    'y': y,
    'rot': rot,
    'z': z,
    'power': power,
    'tone': tone,
    'angle': angle,
    'reach': reach,
    'label': label,
  };
  static StudioObject _read(Map row) => StudioObject(
    k: _number(row, 'k', 0, 30),
    x: _number(row, 'x', 0, 5000),
    y: _number(row, 'y', 0, 5000),
    rot: _number(row, 'rot', 0, 3),
    z: _number(row, 'z', 50, 160),
    power: _number(row, 'power', 0, 100),
    tone: _number(row, 'tone', 0, 2),
    angle: _number(row, 'angle', -50, 50),
    reach: _number(row, 'reach', 80, 480),
    label: _label(row),
  );
  static const sizes = <(int, int)>[
    (151, 68),
    (154, 46),
    (89, 77),
    (153, 74),
    (78, 112),
    (82, 63),
    (142, 56),
    (62, 62),
    (75, 110),
    (88, 88),
    (265, 18),
    (130, 23),
    (162, 28),
    (100, 55),
    (104, 59),
    (162, 91),
    (65, 62),
    (151, 80),
    (250, 108),
    (176, 95),
    (238, 62),
    (128, 80),
    (202, 84),
    (246, 157),
    (165, 165),
    (152, 152),
    (144, 172),
    (136, 136),
    (110, 110),
    (166, 73),
    (183, 54),
  ];
  double get width => (rot.isEven ? sizes[k].$1 : sizes[k].$2) * z / 100;
  double get height => (rot.isEven ? sizes[k].$2 : sizes[k].$1) * z / 100;
  bool get rug => k == 23 || k == 24;
  bool get opening => k == 10 || k == 11;
  StudioRect get bounds =>
      StudioRect(x - width / 2, y - height / 2, x + width / 2, y + height / 2);
  StudioRect get occupied {
    final b = bounds;
    if (k != 11) return b;
    return StudioRect(
      b.left - (rot == 1 ? 76 : 0),
      b.top - (rot == 2 ? 76 : 0),
      b.right + (rot == 3 ? 76 : 0),
      b.bottom + (rot == 0 ? 76 : 0),
    );
  }
}

final class StudioTable {
  const StudioTable({
    this.x = 0,
    this.y = 0,
    this.rot = 0,
    this.a = 0,
    this.m = 0,
    this.chair = 0,
    this.tint = 0,
    this.leather = 0,
  });
  final int x;
  final int y;
  final int rot;
  final int a;
  final int m;
  final int chair;
  final int tint;
  final int leather;

  StudioTable copyWith({
    int? x,
    int? y,
    int? rot,
    int? a,
    int? m,
    int? chair,
    int? tint,
    int? leather,
  }) => StudioTable(
    x: x ?? this.x,
    y: y ?? this.y,
    rot: rot ?? this.rot,
    a: a ?? this.a,
    m: m ?? this.m,
    chair: chair ?? this.chair,
    tint: tint ?? this.tint,
    leather: leather ?? this.leather,
  );
  bool get parked => x == 0 && y == 0;
  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'rot': rot,
    'a': a,
    'm': m,
    'chair': chair,
    'tint': tint,
    'leather': leather,
  };
  static StudioTable _read(Map row) => StudioTable(
    x: _number(row, 'x', 0, 5000),
    y: _number(row, 'y', 0, 5000),
    rot: _number(row, 'rot', 0, 3),
    a: _number(row, 'a', 0, 8),
    m: _number(row, 'm', 0, 11),
    chair: _number(row, 'chair', 0, 3),
    tint: _number(row, 'tint', 0, 16777215),
    leather: _number(row, 'leather', 0, 16777215),
  );
  StudioRect get bounds => StudioRect(x - 83.0, y - 83.0, x + 83.0, y + 83.0);
}

final class StudioPlan {
  const StudioPlan({
    this.w = 1232,
    this.h = 770,
    this.shape = 0,
    this.turn = 0,
    this.span = 0,
    this.depth = 0,
    this.offset = 0,
    this.floor = 0,
    this.depth3d = true,
    this.walls = const [],
    this.objects = const [],
    this.tables = const {},
  });
  final int w;
  final int h;
  final int shape;
  final int turn;
  final int span;
  final int depth;
  final int offset;
  final int floor;
  final bool depth3d;
  final List<StudioWall> walls;
  final List<StudioObject> objects;
  final Map<String, StudioTable> tables;

  StudioPlan copyWith({
    int? w,
    int? h,
    int? shape,
    int? turn,
    int? span,
    int? depth,
    int? offset,
    int? floor,
    bool? depth3d,
    List<StudioWall>? walls,
    List<StudioObject>? objects,
    Map<String, StudioTable>? tables,
  }) => StudioPlan(
    w: w ?? this.w,
    h: h ?? this.h,
    shape: shape ?? this.shape,
    turn: turn ?? this.turn,
    span: span ?? this.span,
    depth: depth ?? this.depth,
    offset: offset ?? this.offset,
    floor: floor ?? this.floor,
    depth3d: depth3d ?? this.depth3d,
    walls: walls ?? this.walls,
    objects: objects ?? this.objects,
    tables: tables ?? this.tables,
  );

  Map<String, dynamic> toJson() => {
    'v': 1,
    'w': w,
    'h': h,
    'shape': shape,
    'turn': turn,
    'span': span,
    'depth': depth,
    'offset': offset,
    'floor': floor,
    'depth3d': depth3d,
    'walls': walls.map((v) => v.toJson()).toList(),
    'objects': objects.map((v) => v.toJson()).toList(),
    'tables': tables.map((key, v) => MapEntry(key, v.toJson())),
  };
  static StudioPlan _read(Map row) => StudioPlan(
    w: _number(row, 'w', 200, 5000),
    h: _number(row, 'h', 200, 5000),
    shape: _number(row, 'shape', 0, 3),
    turn: _number(row, 'turn', 0, 3),
    span: _number(row, 'span', 0, 5000),
    depth: _number(row, 'depth', 0, 5000),
    offset: _number(row, 'offset', 0, 5000),
    floor: _number(row, 'floor', 0, 11),
    depth3d: row['depth3d'] as bool,
    walls: [for (final e in row['walls'] as List) StudioWall._read(e as Map)],
    objects: [
      for (final e in row['objects'] as List) StudioObject._read(e as Map),
    ],
    tables: {
      for (final e in (row['tables'] as Map).entries)
        e.key as String: StudioTable._read(e.value as Map),
    },
  );
  int get baseW => turn.isOdd ? h : w;
  int get baseH => turn.isOdd ? w : h;
  bool get validOutline =>
      shape == 0 ||
      (span >= 30 &&
          span <= baseW - 30 &&
          depth >= 30 &&
          depth <= baseH - 30 &&
          (shape == 1 || (offset >= 30 && offset + span <= baseW - 30)));
  StudioPoint _xy(int x, int y) => switch (turn) {
    1 => (x: w - y, y: x),
    2 => (x: w - x, y: h - y),
    3 => (x: y, y: h - x),
    _ => (x: x, y: y),
  };
  List<StudioPoint> get points {
    final a = baseW, b = baseH, k = b - depth, r = offset + span;
    return [
      _xy(0, 0),
      _xy(a, 0),
      ...switch (shape) {
        1 => [_xy(a, k), _xy(a - span, k), _xy(a - span, b)],
        2 => [_xy(a, b), _xy(r, b), _xy(r, k), _xy(offset, k), _xy(offset, b)],
        3 => [_xy(a, k), _xy(r, k), _xy(r, b), _xy(offset, b), _xy(offset, k)],
        _ => [_xy(a, b)],
      },
      _xy(0, shape == 3 ? k : b),
    ];
  }

  List<StudioRect> get cuts {
    final b = baseH, k = b - depth;
    StudioRect cut(int a, int c) {
      final s = _xy(a, k), e = _xy(c, b);
      return StudioRect(
        (s.x < e.x ? s.x : e.x).toDouble(),
        (s.y < e.y ? s.y : e.y).toDouble(),
        (s.x > e.x ? s.x : e.x).toDouble(),
        (s.y > e.y ? s.y : e.y).toDouble(),
      );
    }

    return switch (shape) {
      1 => [cut(baseW - span, baseW)],
      2 => [cut(offset, offset + span)],
      3 => [cut(0, offset), cut(offset + span, baseW)],
      _ => [],
    };
  }

  bool contains(StudioRect b, {bool checkWalls = true}) =>
      b.left >= 0 &&
      b.top >= 0 &&
      b.right <= w &&
      b.bottom <= h &&
      !cuts.any(b.intersects) &&
      (!checkWalls || !walls.any((s) => b.intersects(s.bounds)));
  static StudioPlan? tryParse(Object? input) {
    if (input is! Map || input['v'] != 1) return null;
    try {
      if ((input['walls'] as List).length > 20 ||
          (input['objects'] as List).length > 80 ||
          (input['tables'] as Map).length > 150)
        return null;
      final p = _read(input);
      if (!p.validOutline ||
          p.walls.any((s) => !p.contains(s.bounds, checkWalls: false)))
        return null;
      if (p.tables.values.any((t) => !t.parked && !p.contains(t.bounds)))
        return null;
      if (p.objects.any((t) => !t.parked && !p.contains(t.occupied)))
        return null;
      return p;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
