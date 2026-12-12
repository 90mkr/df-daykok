// 노트 쓰기(필기) — 대표님 12-12: 글 몇 줄 적는 메모가 아니라 제대로 된 드로잉.
// 작성 화면은 전면으로 크게 열리고, 완료하면 노트(메모·일기) 안에 한 장으로 들어간다.
// 바깥 틀은 깔끔하게, 종이 안은 마음대로.
//
// ─ 펜 다섯: 만년필(필압·속도로 굵기가 변함) · 볼펜 · 연필(종이 결) · 붓펜(끝이 가늘어짐) · 형광펜(겹쳐도 진해지지 않음)
// ─ 펜마다 색·굵기를 따로 기억(다음에 열어도 그대로). 색: 기본 판 + 최근 쓴 색 + 직접 고르기
// ─ 지우개: 획 지우개(닿은 획 통째로) / 부분 지우개(문지른 곳만). 스타일러스 뒤쪽(지우개 쪽)으로 문지르면 바로 지움
// ─ 종이: 무지·줄·모눈·점 + 종이 색
// ─ 스타일러스를 한 번 쓰면 손가락은 화면 옮기기로(손바닥이 닿아도 안 그려짐). 설정에서 바꿀 수 있음
// ─ 두 손가락: 확대·이동, 톡 치면 되돌리기
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/att.dart';
import '../core/blob.dart';
import '../core/deco.dart' show kPens;
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'memo.dart' show pickPhoto;

// 작성 화면은 테마와 상관없이 늘 밝은 종이 위 (글자·단추 색 고정)
const _ink = Color(0xFF1B2437);
const _sub = Color(0xFF7D8492);
const _rule = Color(0x1F1B2437);
const _surface = Color(0xFFFFFFFF);

enum Pen { fountain, ball, pencil, brush, marker }

String _penName(Pen p) => switch (p) {
      Pen.fountain => tr('만년필'),
      Pen.ball => tr('볼펜'),
      Pen.pencil => tr('연필'),
      Pen.brush => tr('붓펜'),
      Pen.marker => tr('형광펜'),
    };

/// 펜마다 굵기 범위 (종이 점 단위)
(double, double) _wRange(Pen p) => switch (p) {
      Pen.marker => (8.0, 36.0),
      Pen.brush => (3.0, 24.0),
      Pen.pencil => (1.0, 9.0),
      _ => (1.0, 12.0),
    };

const _defW = {Pen.fountain: 3.0, Pen.ball: 2.2, Pen.pencil: 2.6, Pen.brush: 9.0, Pen.marker: 18.0};
const _defC = {Pen.fountain: 0xFF1B2437, Pen.ball: 0xFF2F6FDE, Pen.pencil: 0xFF4A5160, Pen.brush: 0xFF1B2437, Pen.marker: 0xFFFFE45C};

// 색 판: 두 줄 아홉 칸. 형광펜은 밝은 색 판
const _inks = <int>[
  0xFF1B2437, 0xFF4A5160, 0xFF9AA0AB, 0xFF7A5434, 0xFFD64545, 0xFFEE8A3C, 0xFFE3B22E, 0xFF3E9E62, 0xFF21A09A, //
  0xFF2F6FDE, 0xFF2D3F9E, 0xFF7E57C8, 0xFFD9578F, 0xFFF2A7B5, 0xFFA8D5BA, 0xFF9CC5F0, 0xFFCDB8EE, 0xFFFFFFFF,
];
const _lites = <int>[
  0xFFFFE45C, 0xFFFFC46B, 0xFFFF9EB5, 0xFFF7A8E0, 0xFFC9A9FF, 0xFF9EC9FF, 0xFF8EE8E0, 0xFFA8EE8E, 0xFFDDF37A, //
];

// 종이 한 장의 크기 (대표님 12-12: 휴대폰·태블릿 어디서 써도 같은 종이 — 태블릿은 가운데 놓이고 둘레는 회색)
const _pw = 420.0, _ph = 594.0; // A4 비율 — 휴대폰은 가로 꽉, 위아래는 회색 (대표님 12-12 참고 앱)
const _pageRect = Rect.fromLTWH(0, 0, _pw, _ph);
const _desk = Color(0xFFE9EBEF);
const _dockH = 92.0; // 아래 펜 꽂이 띠 높이

// 종이
// 대표님 12-12: 배경(종이)은 여러 가지 — 펜 꽂이의 종이 단추에서 고름
const _papers = ['plain', 'lined', 'wide', 'grid', 'grid_s', 'dot', 'cornell', 'todo', 'planner', 'manuscript', 'music', 'boxes'];
String _paperName(String k) => switch (k) {
      'lined' => tr('줄'),
      'wide' => tr('넓은 줄'),
      'grid' => tr('모눈'),
      'grid_s' => tr('작은 모눈'),
      'dot' => tr('점'),
      'cornell' => tr('코넬 노트'),
      'todo' => tr('할 일'),
      'planner' => tr('하루 계획'),
      'manuscript' => tr('원고지'),
      'music' => tr('오선지'),
      'boxes' => tr('칸 나누기'),
      _ => tr('무지'),
    };
const _paperColors = <int>[0xFFFFFFFF, 0xFFFBF7EC, 0xFFFFF6DA, 0xFFFDEFF2, 0xFFEEF8F1, 0xFFF0F5FC, 0xFFF4F5F7];

// ───────────────────────── 획 ─────────────────────────

class _Pt {
  final Offset o;
  final double p; // 누른 힘 0~1 (손가락·마우스는 속도로 짐작)
  const _Pt(this.o, this.p);
}

class _Stroke {
  final Pen? pen; // null = 부분 지우개
  final Color c;
  final double w;
  final List<_Pt> pts = [];
  Rect box = Rect.zero;
  _Stroke(this.pen, this.c, this.w);
  bool get erase => pen == null;
  void add(_Pt q) {
    pts.add(q);
    final r = Rect.fromCircle(center: q.o, radius: 0.5);
    box = pts.length == 1 ? r : box.expandToInclude(r);
  }
}

ui.Image? _grain; // 연필 종이 결
final _ident = Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

Future<void> _makeGrain() async {
  if (_grain != null) return;
  const n = 64;
  final r = math.Random(11);
  final px = Uint8List(n * n * 4);
  for (var i = 0; i < n * n; i++) {
    final a = r.nextDouble();
    px[i * 4 + 3] = (a < 0.12 ? 40 + r.nextInt(80) : 170 + r.nextInt(86));
  }
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(px, n, n, ui.PixelFormat.rgba8888, done.complete);
  _grain = await done.future;
}

/// 점마다 굵기
double _wAt(_Stroke s, int i) {
  final p = s.pts[i].p;
  final n = s.pts.length;
  switch (s.pen) {
    case Pen.fountain:
      return s.w * (0.42 + 0.9 * p);
    case Pen.ball:
      return s.w * (0.82 + 0.3 * p);
    case Pen.pencil:
      return s.w * (0.7 + 0.5 * p);
    case Pen.brush:
      final t = math.min(1.0, math.min((i + 1) / 7, (n - i) / 5));
      return s.w * (0.16 + 1.3 * p) * (0.3 + 0.7 * t);
    default:
      return s.w;
  }
}

Path _line(List<_Pt> pts) {
  final p = Path()..moveTo(pts.first.o.dx, pts.first.o.dy);
  if (pts.length == 1) {
    p.lineTo(pts.first.o.dx + 0.01, pts.first.o.dy);
    return p;
  }
  for (var i = 1; i < pts.length - 1; i++) {
    final a = pts[i].o, m = (pts[i].o + pts[i + 1].o) / 2;
    p.quadraticBezierTo(a.dx, a.dy, m.dx, m.dy);
  }
  p.lineTo(pts.last.o.dx, pts.last.o.dy);
  return p;
}

void _smooth(Path p, List<Offset> q, bool first) {
  if (first) {
    p.moveTo(q[0].dx, q[0].dy);
  } else {
    p.lineTo(q[0].dx, q[0].dy);
  }
  for (var i = 1; i < q.length - 1; i++) {
    final m = (q[i] + q[i + 1]) / 2;
    p.quadraticBezierTo(q[i].dx, q[i].dy, m.dx, m.dy);
  }
  p.lineTo(q.last.dx, q.last.dy);
}

/// 굵기가 변하는 획: 테두리를 한 덩어리로 채운다 (획 하나 = 한 번 그림)
void _fill(Canvas c, _Stroke s) {
  final pts = s.pts, n = pts.length;
  final paint = Paint()
    ..color = s.c
    ..isAntiAlias = true;
  if (n < 3) {
    for (var i = 0; i < n; i++) {
      c.drawCircle(pts[i].o, _wAt(s, i) / 2, paint);
    }
    if (n == 2) {
      c.drawLine(pts[0].o, pts[1].o, Paint()
        ..color = s.c
        ..strokeWidth = _wAt(s, 1)
        ..strokeCap = StrokeCap.round);
    }
    return;
  }
  final ws = List<double>.generate(n, (i) => _wAt(s, i) / 2);
  final l = <Offset>[], r = <Offset>[];
  for (var i = 0; i < n; i++) {
    final d = pts[math.min(n - 1, i + 1)].o - pts[math.max(0, i - 1)].o;
    final len = d.distance;
    final nr = len < 1e-6 ? Offset.zero : Offset(-d.dy / len, d.dx / len);
    l.add(pts[i].o + nr * ws[i]);
    r.add(pts[i].o - nr * ws[i]);
  }
  final path = Path();
  _smooth(path, l, true);
  _smooth(path, r.reversed.toList(), false);
  path.close();
  c.drawPath(path, paint);
  c.drawCircle(pts.first.o, ws.first, paint);
  c.drawCircle(pts.last.o, ws.last, paint);
  // 날카롭게 꺾인 곳은 둥근 점으로 메움
  for (var i = 1; i < n - 1; i++) {
    final a = pts[i].o - pts[i - 1].o, b = pts[i + 1].o - pts[i].o;
    final la = a.distance, lb = b.distance;
    if (la < 1e-6 || lb < 1e-6) continue;
    if ((a.dx * b.dx + a.dy * b.dy) / (la * lb) < 0.35) c.drawCircle(pts[i].o, ws[i], paint);
  }
}

void _paintStroke(Canvas c, _Stroke s) {
  if (s.pts.isEmpty) return;
  final b = s.box.inflate(s.w * 1.6 + 2);
  if (s.erase) {
    final p = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(_line(s.pts), p);
    return;
  }
  switch (s.pen!) {
    case Pen.marker:
      // 한 획을 한 덩어리로 옅게: 겹친 곳이 진해지지 않고, 아래 글씨는 비쳐 보임
      c.saveLayer(b, Paint()
        ..color = const Color(0x8C000000)
        ..blendMode = BlendMode.multiply);
      c.drawPath(
          _line(s.pts),
          Paint()
            ..color = s.c.withAlpha(255)
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.w
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
      c.restore();
    case Pen.pencil:
      c.saveLayer(b, Paint()..color = const Color(0xE6000000));
      _fill(c, s);
      final g = _grain;
      if (g != null) {
        c.drawRect(b, Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ImageShader(g, TileMode.repeated, TileMode.repeated, _ident));
      }
      c.restore();
    default:
      _fill(c, s);
  }
}

void _paintPaper(Canvas c, Size size, String kind, Color color, double scale) {
  c.drawRect(Offset.zero & size, Paint()..color = color);
  final w = size.width, h = size.height;
  Paint ln(int argb, [double k = 1]) => Paint()
    ..color = Color(argb)
    ..strokeWidth = k / scale;
  final line = ln(0x262F4A78);
  final faint = ln(0x1C2F4A78);
  final accent = ln(0x4DE06A6A); // 여백 선 (옅은 빨강)
  void rows(double from, double gap, Paint p, {double x0 = 0, double? x1}) {
    for (var y = from; y < h - 6; y += gap) {
      c.drawLine(Offset(x0, y), Offset(x1 ?? w, y), p);
    }
  }

  void grid(double gap, Paint p) {
    for (var y = gap / 2; y < h; y += gap) {
      c.drawLine(Offset(0, y), Offset(w, y), p);
    }
    for (var x = gap / 2; x < w; x += gap) {
      c.drawLine(Offset(x, 0), Offset(x, h), p);
    }
  }

  switch (kind) {
    case 'lined':
      rows(36, 30, line);
    case 'wide':
      rows(44, 40, line);
    case 'grid':
      grid(20, faint);
    case 'grid_s':
      grid(12, ln(0x142F4A78));
    case 'dot':
      final d = Paint()..color = const Color(0x3D2F4A78);
      for (var y = 10.0; y < h; y += 20) {
        for (var x = 10.0; x < w; x += 20) {
          c.drawCircle(Offset(x, y), 1.05, d);
        }
      }
    case 'cornell':
      c.drawLine(Offset(0, 64), Offset(w, 64), line);
      c.drawLine(Offset(112, 64), Offset(112, h - 120), accent);
      rows(94, 30, faint, x0: 112);
      c.drawLine(Offset(0, h - 120), Offset(w, h - 120), line);
    case 'todo':
      final box = ln(0x592F4A78);
      for (var y = 60.0; y < h - 20; y += 36) {
        c.drawLine(Offset(16, y), Offset(w - 16, y), faint);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(20, y - 24, 14, 14), const Radius.circular(3)), box..style = PaintingStyle.stroke);
      }
    case 'planner':
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 16, _pw - 32, 52), const Radius.circular(8)), ln(0x332F4A78)..style = PaintingStyle.stroke);
      c.drawLine(const Offset(70, 84), Offset(70, h - 16), accent);
      var hour = 6;
      final tp = TextPainter(textDirection: TextDirection.ltr);
      for (var y = 84.0; y < h - 20 && hour <= 24; y += 26, hour++) {
        c.drawLine(Offset(16, y), Offset(w - 16, y), faint);
        tp
          ..text = TextSpan(text: '${hour.toString().padLeft(2, '0')}:00', style: const TextStyle(fontFamily: 'Pretendard', fontSize: 9, color: Color(0x802F4A78)))
          ..layout();
        tp.paint(c, Offset(22, y + 6));
      }
    case 'manuscript':
      final red = ln(0x55D86A6A);
      const cell = 20.0, gapRow = 8.0;
      final cols = ((w - 20) / cell).floor();
      final x0 = (w - cols * cell) / 2;
      for (var y = 20.0; y + cell < h - 10; y += cell + gapRow) {
        c.drawRect(Rect.fromLTWH(x0, y, cols * cell, cell), red..style = PaintingStyle.stroke);
        for (var k = 1; k < cols; k++) {
          c.drawLine(Offset(x0 + k * cell, y), Offset(x0 + k * cell, y + cell), red);
        }
      }
    case 'music':
      final m = ln(0x402F4A78);
      for (var y = 50.0; y + 32 < h - 10; y += 62) {
        for (var k = 0; k < 5; k++) {
          c.drawLine(Offset(20, y + k * 8), Offset(w - 20, y + k * 8), m);
        }
      }
    case 'boxes':
      final b = ln(0x332F4A78)..style = PaintingStyle.stroke;
      const m = 14.0, g = 10.0;
      final bw = (w - m * 2 - g) / 2, bh = (h - m * 2 - g * 2) / 3;
      for (var r = 0; r < 3; r++) {
        for (var k = 0; k < 2; k++) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(m + k * (bw + g), m + r * (bh + g), bw, bh), const Radius.circular(10)), b);
        }
      }
  }
}

class _PaperPainter extends CustomPainter {
  final String kind;
  final Color color;
  final double scale;
  final Offset pan;
  final bool page; // true: 책상(회색) 위에 정해진 크기 종이 한 장
  final bool thumb; // 고르기 창의 작은 그림 (종이 한 장을 줄여서)
  _PaperPainter(this.kind, this.color, this.scale, this.pan, {this.page = false, this.thumb = false});
  @override
  void paint(Canvas c, Size size) {
    if (thumb) {
      final k = size.width / _pw;
      c.scale(k);
      _paintPaper(c, _pageRect.size, kind, color, k);
      return;
    }
    if (!page) {
      _paintPaper(c, size, kind, color, scale);
      return;
    }
    c.drawRect(Offset.zero & size, Paint()..color = _desk);
    c.save();
    c.translate(pan.dx, pan.dy);
    c.scale(scale);
    c.clipRect(_pageRect);
    _paintPaper(c, _pageRect.size, kind, color, scale);
    c.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter o) => o.kind != kind || o.color != color || o.scale != scale || o.pan != pan;
}

/// 직선·정원·정사각형: 누른 곳 a 에서 지금 b 까지
List<_Pt> _formPts(int form, Offset a, Offset b) {
  const p = 0.6;
  if (form == 1) {
    var d = b - a;
    // 가로·세로·45도 가까이면 붙임
    const step = math.pi / 4;
    final ang = d.direction, near = (ang / step).roundToDouble() * step;
    if ((ang - near).abs() < 0.07) d = Offset.fromDirection(near, d.distance);
    return [for (var i = 0; i <= 24; i++) _Pt(a + d * (i / 24), p)];
  }
  final dx = b.dx - a.dx, dy = b.dy - a.dy;
  final side = math.max(dx.abs(), dy.abs());
  final sx = dx < 0 ? -1.0 : 1.0, sy = dy < 0 ? -1.0 : 1.0;
  final c = a + Offset(sx * side / 2, sy * side / 2);
  if (form == 2) {
    final r = side / 2;
    return [for (var i = 0; i <= 72; i++) _Pt(c + Offset.fromDirection(i / 72 * math.pi * 2 - math.pi / 2, r), p)];
  }
  final k = [a, Offset(a.dx + sx * side, a.dy), Offset(a.dx + sx * side, a.dy + sy * side), Offset(a.dx, a.dy + sy * side), a];
  return [
    for (var i = 0; i < 4; i++)
      for (var j = 0; j < 10; j++) _Pt(Offset.lerp(k[i], k[i + 1], j / 10)!, p),
    _Pt(a, p),
  ];
}

void _dash(Canvas c, Path p, Paint paint, {double on = 5, double off = 4}) {
  for (final m in p.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      c.drawPath(m.extractPath(d, math.min(d + on, m.length)), paint);
      d += on + off;
    }
  }
}

bool _inPoly(Offset p, List<Offset> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) inside = !inside;
  }
  return inside;
}

/// 손으로 그린 선·동그라미·네모를 반듯하게 (못 알아보면 null)
List<_Pt>? _shapeOf(List<_Pt> pts) {
  if (pts.length < 8) return null;
  final os = [for (final t in pts) t.o];
  var box = Rect.fromPoints(os.first, os.first);
  for (final o in os) {
    box = box.expandToInclude(Rect.fromPoints(o, o));
  }
  final diag = math.max(1.0, math.sqrt(box.width * box.width + box.height * box.height));
  if (diag < 24) return null;
  const p = 0.6;
  // 곧은 선
  final a = os.first, b = os.last, ab = b - a;
  final len = ab.distance;
  if (len > diag * 0.8) {
    var dev = 0.0;
    for (final o in os) {
      final v = o - a;
      dev = math.max(dev, ((v.dx * ab.dy - v.dy * ab.dx) / len).abs());
    }
    if (dev < len * 0.07) {
      return [for (var i = 0; i <= 24; i++) _Pt(Offset.lerp(a, b, i / 24)!, p)];
    }
    return null;
  }
  // 닫힌 모양: 처음과 끝이 가까워야
  if ((os.first - os.last).distance > diag * 0.28) return null;
  final cx = box.center.dx, cy = box.center.dy, rx = math.max(1.0, box.width / 2), ry = math.max(1.0, box.height / 2);
  var err = 0.0;
  for (final o in os) {
    final e = math.sqrt(math.pow((o.dx - cx) / rx, 2) + math.pow((o.dy - cy) / ry, 2));
    err += (e - 1).abs();
  }
  err /= os.length;
  // 네모: 점이 대부분 가장자리 가까이 + 모서리 근처까지 감
  final m = math.min(box.width, box.height) * 0.14;
  var nearEdge = 0, corners = 0;
  for (final o in os) {
    final dl = (o.dx - box.left).abs(), dr = (o.dx - box.right).abs(), dt = (o.dy - box.top).abs(), db = (o.dy - box.bottom).abs();
    if (math.min(math.min(dl, dr), math.min(dt, db)) < m) nearEdge++;
  }
  for (final k in [box.topLeft, box.topRight, box.bottomLeft, box.bottomRight]) {
    if (os.any((o) => (o - k).distance < math.min(box.width, box.height) * 0.22)) corners++;
  }
  if (corners >= 3 && nearEdge / os.length > 0.85) {
    final cs = [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft, box.topLeft];
    return [
      for (var i = 0; i < 4; i++)
        for (var j = 0; j < 10; j++) _Pt(Offset.lerp(cs[i], cs[i + 1], j / 10)!, p),
      _Pt(box.topLeft, p),
    ];
  }
  if (err < 0.17) {
    return [for (var i = 0; i <= 64; i++) _Pt(Offset(cx + rx * math.cos(i / 64 * math.pi * 2 - math.pi / 2), cy + ry * math.sin(i / 64 * math.pi * 2 - math.pi / 2)), p)];
  }
  return null;
}

class _InkPainter extends CustomPainter {
  final ui.Picture pic;
  final _Stroke? live;
  final double scale;
  final Offset pan;
  final Offset? ring; // 지우개 자리 (종이 좌표)
  final double ringR;
  final int tick;
  final List<_Stroke> lsel; // 올가미로 고른 획 (옮기는 중이면 아래 값만큼 움직여 그림)
  final Rect? lbox;
  final Offset loff;
  final double lk;
  final List<Offset>? lasso; // 긋고 있는 올가미 줄
  _InkPainter(this.pic, this.live, this.scale, this.pan, this.ring, this.ringR, this.tick, {this.lsel = const [], this.lbox, this.loff = Offset.zero, this.lk = 1, this.lasso});
  @override
  void paint(Canvas c, Size size) {
    c.saveLayer(Offset.zero & size, Paint());
    c.translate(pan.dx, pan.dy);
    c.scale(scale);
    c.clipRect(_pageRect);
    c.drawPicture(pic);
    final bx = lbox;
    if (lsel.isNotEmpty && bx != null) {
      c.save();
      c.translate(bx.left + loff.dx, bx.top + loff.dy);
      c.scale(lk);
      c.translate(-bx.left, -bx.top);
      for (final s in lsel) {
        _paintStroke(c, s);
      }
      c.restore();
    }
    if (live != null) _paintStroke(c, live!);
    c.restore();
    final line = Paint()
      ..color = const Color(0xCC2F6FDE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final ls = lasso;
    if (ls != null && ls.length > 1) {
      final p = Path()..moveTo(ls.first.dx * scale + pan.dx, ls.first.dy * scale + pan.dy);
      for (final o in ls.skip(1)) {
        p.lineTo(o.dx * scale + pan.dx, o.dy * scale + pan.dy);
      }
      c.drawPath(p..close(), Paint()..color = const Color(0x0F2F6FDE));
      _dash(c, p, line);
    }
    if (lsel.isNotEmpty && bx != null) {
      final r = Rect.fromLTWH(bx.left + loff.dx, bx.top + loff.dy, bx.width * lk, bx.height * lk);
      final sr = Rect.fromLTRB(r.left * scale + pan.dx, r.top * scale + pan.dy, r.right * scale + pan.dx, r.bottom * scale + pan.dy).inflate(8);
      c.drawRect(sr, Paint()..color = const Color(0x0A2F6FDE));
      _dash(c, Path()..addRect(sr), line);
    }
    if (ring != null) {
      final o = ring! * scale + pan;
      c.drawCircle(o, ringR * scale, Paint()..color = const Color(0x141B2437));
      c.drawCircle(
          o,
          ringR * scale,
          Paint()
            ..color = const Color(0x661B2437)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);
    }
  }

  @override
  bool shouldRepaint(_InkPainter o) => true;
}

// ───────────────────────── 글상자 · 사진 ─────────────────────────

class _Item {
  final String kind; // text | photo
  Offset c;
  double s;
  double r;
  String text;
  Color color;
  double fs;
  int box; // 0 없음 · 1 선 · 2 바탕
  Color boxC;
  String? b64; // 사진 원본 (다시 고칠 자료용)
  ui.Image? img;
  String font; // 글꼴 id (kPens, '' = 기본)
  bool bold, italic, under;
  int align; // 0 왼쪽 · 1 가운데 · 2 오른쪽
  double? bw; // 글상자 폭 (null = 글 길이만큼, 280 까지) — 대표님 12-12: 원하는 폭으로 딱 잡히게
  _Item(this.kind, this.c, {this.s = 1, this.r = 0, this.text = '', this.color = const Color(0xFF1B2437), this.fs = 22, this.box = 0, this.boxC = const Color(0xFFFFF1B8), this.b64, this.img, this.font = '', this.bold = false, this.italic = false, this.under = false, this.align = 1, this.bw});
  _Item copy() => _Item(kind, c, s: s, r: r, text: text, color: color, fs: fs, box: box, boxC: boxC, b64: b64, img: img, font: font, bold: bold, italic: italic, under: under, align: align, bw: bw);

  TextPainter? _tp;
  String _tpKey = '';
  TextPainter tp() {
    final k = '$text|${color.toARGB32()}|$fs|$font|$bold|$italic|$under|$align|$bw';
    if (_tp == null || _tpKey != k) {
      _tp = TextPainter(
        text: TextSpan(text: text.isEmpty ? ' ' : text, style: style()),
        textDirection: TextDirection.ltr,
        textAlign: talign,
      );
      final w = bw;
      if (w != null) {
        _tp!.layout(minWidth: w, maxWidth: w);
      } else {
        _tp!.layout(maxWidth: 280);
      }
      _tpKey = k;
    }
    return _tp!;
  }

  TextAlign get talign => const [TextAlign.left, TextAlign.center, TextAlign.right][align.clamp(0, 2)];

  TextStyle style() {
    final f = kPens.firstWhere((e) => e.$1 == font, orElse: () => kPens.first);
    return TextStyle(
      fontFamily: f.$3 ?? 'Pretendard',
      fontSize: fs * f.$4,
      height: 1.35,
      color: color,
      letterSpacing: f.$3 == null ? -0.3 : 0,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      decoration: under ? TextDecoration.underline : TextDecoration.none,
      decorationColor: color,
    );
  }

  double get pad => box == 0 ? 4 : 12;

  Size get base {
    if (kind == 'photo') {
      final im = img;
      if (im == null) return const Size(200, 150);
      const w = 220.0;
      return Size(w, w * im.height / im.width);
    }
    final t = tp();
    return Size(t.width + pad * 2, t.height + pad * 1.6);
  }

  /// 종이 좌표 q 가 이 글상자·사진 위인가
  bool hit(Offset q) {
    final d = q - c;
    final cs = math.cos(-r), sn = math.sin(-r);
    final x = (d.dx * cs - d.dy * sn) / s, y = (d.dx * sn + d.dy * cs) / s;
    final b = base;
    return x.abs() <= b.width / 2 + 8 && y.abs() <= b.height / 2 + 8;
  }

  /// 모서리 (sx, sy = ±1) 의 종이 좌표
  Offset corner(double sx, double sy) {
    final b = base;
    final v = Offset(sx * (b.width / 2 + 7) * s, sy * (b.height / 2 + 7) * s);
    final cs = math.cos(r), sn = math.sin(r);
    return c + Offset(v.dx * cs - v.dy * sn, v.dx * sn + v.dy * cs);
  }
}

void _paintItem(Canvas c, _Item it, {bool sel = false, double z = 1, bool hideText = false}) {
  final b = it.base;
  c.save();
  c.translate(it.c.dx, it.c.dy);
  c.rotate(it.r);
  c.scale(it.s);
  final rect = Rect.fromCenter(center: Offset.zero, width: b.width, height: b.height);
  if (it.kind == 'photo') {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    c.drawRRect(rr, Paint()
      ..color = const Color(0x1F1B2437)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    final im = it.img;
    if (im != null) {
      c.save();
      c.clipRRect(rr);
      c.drawImageRect(im, Offset.zero & Size(im.width.toDouble(), im.height.toDouble()), rect, Paint()..filterQuality = FilterQuality.medium);
      c.restore();
    } else {
      c.drawRRect(rr, Paint()..color = const Color(0xFFEDEFF3));
    }
  } else {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    if (it.box == 2) c.drawRRect(rr, Paint()..color = it.boxC);
    if (it.box == 1) {
      c.drawRRect(rr, Paint()
        ..color = it.color.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2);
    }
    final t = it.tp();
    if (!hideText) t.paint(c, Offset(-t.width / 2, -t.height / 2));
  }
  if (sel) {
    c.drawRect(rect.inflate(7), Paint()
      ..color = const Color(0xCC2F6FDE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / (it.s * z));
  }
  c.restore();
}

class _ItemsPainter extends CustomPainter {
  final List<_Item> items;
  final _Item? sel;
  final double scale;
  final Offset pan;
  final int tick;
  final _Item? editing;
  _ItemsPainter(this.items, this.sel, this.scale, this.pan, this.tick, [this.editing]);
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.translate(pan.dx, pan.dy);
    c.scale(scale);
    c.clipRect(_pageRect);
    for (final it in items) {
      _paintItem(c, it, sel: identical(it, sel), z: scale, hideText: identical(it, editing));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_ItemsPainter o) => true;
}

class _Page {
  final List<_Stroke> s;
  final List<_Item> i;
  final List<_Snap> undo;
  final List<_Snap> redo;
  _Page(this.s, this.i, this.undo, this.redo);
  _Page.empty() : this([], [], [], []);
  bool get empty => s.isEmpty && i.isEmpty;
}

class _Snap {
  final List<_Stroke> s;
  final List<_Item> i;
  _Snap(this.s, this.i);
}

// ───────────────────────── 화면 ─────────────────────────

/// 필기 화면의 결과: 보여 줄 그림(PNG) + 다시 열어 고칠 자료(획)
class DrawOut {
  final Uint8List png;
  final Uint8List data;
  const DrawOut(this.png, this.data);
}

Future<DrawOut?> _openDraw(BuildContext context, {String? demo, Map<String, dynamic>? init}) =>
    Navigator.of(context).push<DrawOut>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => DrawPage(demo: demo, init: init)));

/// 화면 확인용 (?draw=demo 등)
Future<void> openDraw(BuildContext context, {String? demo}) => _openDraw(context, demo: demo);

/// 새 필기 → 붙임 이름 (취소·실패면 null). 다시 고칠 자료는 「이름+v」에 같이 둔다
Future<String?> newDrawAtt(BuildContext context) async {
  final r = await _openDraw(context);
  if (r == null) return null;
  final id = await putAtt(r.png, 'd');
  if (id != null) await saveBlob('${id}v', r.data);
  return id;
}

/// 붙인 필기를 다시 열어 이어 쓰기 → 바뀐 새 이름 (그대로면 null). 예전 필기(자료 없음)는 크게 보기만
Future<String?> editDrawAtt(BuildContext context, String id) async {
  Map<String, dynamic>? init;
  try {
    final b = await loadBlob('${id}v');
    if (b != null) init = jsonDecode(utf8.decode(b)) as Map<String, dynamic>;
  } catch (_) {}
  if (!context.mounted) return null;
  if (init == null) {
    viewAtt(context, id);
    return null;
  }
  final r = await _openDraw(context, init: init);
  if (r == null) return null;
  final nid = await putAtt(r.png, 'd');
  if (nid == null) return null;
  await saveBlob('${nid}v', r.data);
  await dropAtt(id);
  return nid;
}

class DrawPage extends StatefulWidget {
  final String? demo;
  final Map<String, dynamic>? init; // 다시 열 때 예전 획
  const DrawPage({super.key, this.demo, this.init});
  @override
  State<DrawPage> createState() => _DrawPageState();
}

class _DrawPageState extends State<DrawPage> {
  final _strokes = <_Stroke>[];
  final _items = <_Item>[]; // 글상자·사진
  final _pages = <_Page>[_Page.empty()]; // 여러 장 — 지금 장은 _strokes·_items 에 펼쳐 두고 넘길 때 담아 둠
  int _pi = 0;
  bool _dirty = false;
  _Item? _sel; // 고른 글상자·사진
  final _undo = <_Snap>[];
  final _redo = <_Snap>[];
  final _stackKey = GlobalKey();
  Timer? _hold; // 길게 눌러 글상자·사진 고르기
  Offset _moveFrom = Offset.zero;
  _Snap? _moveSnap;
  bool _moved = false;
  bool _wasSel = false;
  double _rs0 = 1, _rr0 = 0;
  Offset _rv0 = Offset.zero;

  // 도구
  Pen _pen = Pen.fountain;
  bool _erasing = false;
  bool _lasso = false; // 올가미 도구
  final _lsel = <_Stroke>[];
  Rect? _lbox;
  Offset _loff = Offset.zero;
  double _lk = 1, _lk0 = 1;
  List<Offset>? _lpath;
  Offset _lFrom = Offset.zero;
  double _ld0 = 1;
  bool _shapeOn = true; // 도형 바로잡기
  int _form = 0; // 선 모양: 0 손으로 · 1 직선 · 2 정원 · 3 정사각형 (대표님 12-12 참고 앱)
  Offset _formA = Offset.zero;
  Timer? _shapeT;
  bool _shaped = false;
  bool _eraseWhole = true;
  double _eraseW = 24;
  final _col = <Pen, Color>{for (final p in Pen.values) p: Color(_defC[p]!)};
  final _wid = <Pen, double>{for (final p in Pen.values) p: _defW[p]!};
  final _recent = <int>[];
  String _paper = 'dot';
  Color _paperC = const Color(0xFFFFFFFF);
  bool _finger = true;
  bool _penSeen = false;
  String? _panel; // 'pen' | 'erase'

  // 지금 긋는 획
  int? _ptr;
  bool _ptrTouch = false;
  DateTime _ptrAt = DateTime.now();
  String _mode = ''; // ink | wipe
  _Stroke? _live;
  Offset _lastScreen = Offset.zero;
  Offset _lastScreenAtDown = Offset.zero;
  Offset? _lastCanvas;
  Offset? _ring;
  _Snap? _wipeSnap;
  bool _wiped = false;
  final _swallow = <int>{}; // 무시하는 손가락(손바닥)

  // 확대·이동
  double _scale = 1;
  Offset _pan = Offset.zero;
  double _fit = 1; // 종이 한 장이 화면에 꼭 맞는 배율
  bool _needFit = true;
  final _touch = <int, Offset>{};
  double _gScale0 = 1;
  Offset _gPan0 = Offset.zero;
  Offset _gFocal0 = Offset.zero;
  double _gDist0 = 1;
  DateTime? _gStart;
  double _gMoved = 0;
  int _gMax = 0;

  Size _size = Size.zero;
  ui.Picture? _pic;
  int _ver = 0, _picVer = -1;
  int _tick = 0;
  bool _busy = false;
  bool _demoDone = false;
  bool _keepPaper = false; // 다시 연 노트는 그 노트의 종이 그대로

  @override
  void initState() {
    super.initState();
    _makeGrain().then((_) {
      if (mounted) setState(() => _ver++);
    });
    _load();
    if (widget.init != null) _fromData(widget.init!);
    final d = widget.demo;
    if (d == 'pen') _panel = 'pen';
    if (d == 'erase') {
      _erasing = true;
      _panel = 'erase';
    }
    if (d == 'add') _panel = 'add';
    if (d == 'paper') WidgetsBinding.instance.addPostFrameCallback((_) => _openPaper());
  }

  @override
  void dispose() {
    _tc.dispose();
    _tf.dispose();
    _hold?.cancel();
    _shapeT?.cancel();
    _pic?.dispose();
    super.dispose();
  }

  // ── 기억 ──
  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final j = jsonDecode(sp.getString('dk_draw') ?? '{}') as Map<String, dynamic>;
      if (!mounted || j.isEmpty) return;
      setState(() {
        final pens = (j['pens'] as Map?) ?? {};
        for (final p in Pen.values) {
          final v = pens[p.name];
          if (v is Map) {
            if (v['c'] is int) _col[p] = Color(v['c'] as int);
            final (lo, hi) = _wRange(p);
            if (v['w'] is num) _wid[p] = (v['w'] as num).toDouble().clamp(lo, hi).toDouble();
          }
        }
        _pen = Pen.values.firstWhere((p) => p.name == j['pen'], orElse: () => _pen);
        if (!_keepPaper && _papers.contains(j['paper'])) _paper = j['paper'] as String;
        if (!_keepPaper && j['pc'] is int) _paperC = Color(j['pc'] as int);
        if (j['ew'] is num) _eraseW = (j['ew'] as num).toDouble().clamp(8.0, 60.0).toDouble();
        if (j['whole'] is bool) _eraseWhole = j['whole'] as bool;
        if (j['finger'] is bool) _finger = j['finger'] as bool;
        if (j['shape'] is bool) _shapeOn = j['shape'] as bool;
        if (j['form'] is int) _form = (j['form'] as int).clamp(0, 3);
        if (j['penSeen'] is bool) _penSeen = j['penSeen'] as bool;
        _recent
          ..clear()
          ..addAll([for (final c in (j['recent'] as List? ?? const [])) if (c is int) c]);
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
          'dk_draw',
          jsonEncode({
            'pens': {for (final p in Pen.values) p.name: {'c': _col[p]!.toARGB32(), 'w': _wid[p]}},
            'pen': _pen.name,
            'paper': _paper,
            'pc': _paperC.toARGB32(),
            'ew': _eraseW,
            'whole': _eraseWhole,
            'finger': _finger,
            'shape': _shapeOn,
            'form': _form,
            'penSeen': _penSeen,
            'recent': _recent,
          }));
    } catch (_) {}
  }

  // ── 다시 고칠 자료 ──
  static String _n(double v) => v.toStringAsFixed(1);

  List<Map<String, Object?>> _encS(List<_Stroke> ss) => [
        for (final s in ss)
          {
            'k': s.pen?.index ?? -1,
            'c': s.c.toARGB32(),
            'w': s.w,
            'p': [for (final t in s.pts) ...[_n(t.o.dx), _n(t.o.dy), t.p.toStringAsFixed(2)]].join(','),
          }
      ];

  List<Map<String, Object?>> _encI(List<_Item> its) => [
        for (final it in its)
          {
            'k': it.kind,
            'x': it.c.dx,
            'y': it.c.dy,
            's': it.s,
            'r': it.r,
            if (it.kind == 'text') ...{'t': it.text, 'c': it.color.toARGB32(), 'fs': it.fs, 'b': it.box, 'bc': it.boxC.toARGB32(), 'f': it.font, if (it.bw != null) 'bw': it.bw, 'st': '${it.bold ? 'b' : ''}${it.italic ? 'i' : ''}${it.under ? 'u' : ''}', 'al': it.align},
            if (it.kind == 'photo') 'img': it.b64,
          }
      ];

  List<_Stroke> _decS(List? l) {
    final out = <_Stroke>[];
    for (final m in (l ?? const [])) {
      final k = (m['k'] as num).toInt();
      final s = _Stroke(k < 0 || k >= Pen.values.length ? null : Pen.values[k], Color(m['c'] as int), (m['w'] as num).toDouble());
      final v = (m['p'] as String).split(',').map(double.parse).toList();
      for (var i = 0; i + 2 < v.length; i += 3) {
        s.add(_Pt(Offset(v[i], v[i + 1]), v[i + 2]));
      }
      if (s.pts.isNotEmpty) out.add(s);
    }
    return out;
  }

  List<_Item> _decI(List? l) {
    final out = <_Item>[];
    for (final m in (l ?? const [])) {
      final it = _Item(m['k'] as String, Offset((m['x'] as num).toDouble(), (m['y'] as num).toDouble()), s: (m['s'] as num).toDouble(), r: (m['r'] as num).toDouble());
      if (it.kind == 'text') {
        it.text = m['t'] as String? ?? '';
        if (m['c'] is int) it.color = Color(m['c'] as int);
        if (m['fs'] is num) it.fs = (m['fs'] as num).toDouble();
        if (m['b'] is int) it.box = m['b'] as int;
        if (m['bc'] is int) it.boxC = Color(m['bc'] as int);
        it.font = m['f'] as String? ?? '';
        if (m['bw'] is num) it.bw = (m['bw'] as num).toDouble();
        final st = m['st'] as String? ?? '';
        it.bold = st.contains('b');
        it.italic = st.contains('i');
        it.under = st.contains('u');
        if (m['al'] is int) it.align = m['al'] as int;
      } else {
        it.b64 = m['img'] as String?;
        if (it.b64 != null) {
          ui.instantiateImageCodec(base64Decode(it.b64!)).then((cd) => cd.getNextFrame()).then((f) {
            it.img = f.image;
            if (mounted) setState(() => _tick++);
          });
        }
      }
      out.add(it);
    }
    return out;
  }

  Uint8List _toData() {
    _stash();
    return Uint8List.fromList(utf8.encode(jsonEncode({
      'v': 2,
      'paper': _paper,
      'pc': _paperC.toARGB32(),
      'pages': [
        for (final pg in _pages) {'s': _encS(pg.s), 'i': _encI(pg.i)}
      ],
    })));
  }

  void _fromData(Map<String, dynamic> j) {
    try {
      if (_papers.contains(j['paper'])) _paper = j['paper'] as String;
      if (j['pc'] is int) _paperC = Color(j['pc'] as int);
      _keepPaper = true;
      final ps = j['pages'];
      _pages.clear();
      if (ps is List && ps.isNotEmpty) {
        for (final m in ps) {
          _pages.add(_Page(_decS(m['s'] as List?), _decI(m['i'] as List?), [], []));
        }
      } else {
        _pages.add(_Page(_decS(j['s'] as List?), _decI(j['i'] as List?), [], []));
      }
      _pi = 0;
      _unstash();
    } catch (_) {
      if (_pages.isEmpty) _pages.add(_Page.empty());
    }
  }

  // ── 여러 장 ──
  /// 지금 장을 목록에 담아 둠
  void _stash() {
    _pages[_pi] = _Page(List.of(_strokes), List.of(_items), List.of(_undo), List.of(_redo));
  }

  /// 목록의 _pi 장을 펼침
  void _unstash() {
    final pg = _pages[_pi];
    _strokes
      ..clear()
      ..addAll(pg.s);
    _items
      ..clear()
      ..addAll(pg.i);
    _undo
      ..clear()
      ..addAll(pg.undo);
    _redo
      ..clear()
      ..addAll(pg.redo);
    _sel = null;
    _lsel.clear();
    _lbox = null;
    _needFit = true;
    _ver++;
  }

  void _goPage(int i) {
    if (i < 0 || i >= _pages.length || i == _pi) return;
    _lClear();
    _stash();
    setState(() {
      _pi = i;
      _unstash();
    });
  }

  void _addPage() {
    _lClear();
    _stash();
    setState(() {
      _pages.insert(_pi + 1, _Page.empty());
      _pi++;
      _unstash();
      _dirty = true;
    });
  }

  Future<void> _delPage() async {
    if (_pages.length < 2) {
      await _clearAll();
      return;
    }
    final emptyNow = _strokes.isEmpty && _items.isEmpty;
    if (!emptyNow && !await confirm(context, tr('이 장을 통째로 지울까요?'), yes: tr('장 지우기'))) return;
    setState(() {
      _pages.removeAt(_pi);
      _pi = math.max(0, _pi - 1);
      _unstash();
      _dirty = true;
    });
  }

  /// 위 띠 오른쪽: 넣기 도구 (글상자 · 사진 — 스티커·테이프는 그림 자료가 생기면 여기에)
  Widget _insertBar() {
    Widget b(IconData i, String tip, VoidCallback on) => Tooltip(
          message: tip,
          child: GestureDetector(
            onTap: on,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(width: 42, height: 32, child: Icon(i, size: 21, color: _ink)),
          ),
        );
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: _rule, width: 1)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        b(Icons.text_fields_rounded, tr('글상자'), _addText),
        b(Icons.add_photo_alternate_outlined, tr('사진'), _addPhoto),
      ]),
    );
  }

  Widget _pagePill() {
    final n = _pages.length;
    final last = _pi == n - 1;
    Widget btn(IconData i, VoidCallback? on, String tip) => Tooltip(
          message: tip,
          child: GestureDetector(
            onTap: on,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(width: 34, height: 32, child: Icon(i, size: 19, color: on == null ? const Color(0x401B2437) : _ink)),
          ),
        );
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _rule, width: 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        btn(Icons.chevron_left_rounded, _pi > 0 ? () => _goPage(_pi - 1) : null, tr('앞 장')),
        GestureDetector(
          onLongPress: _delPage,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '${_pi + 1}', style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
                TextSpan(text: '  /  $n', style: const TextStyle(fontWeight: FontWeight.w300, color: _sub)),
              ]),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ),
        last ? btn(Icons.add_rounded, _addPage, tr('새 장')) : btn(Icons.chevron_right_rounded, () => _goPage(_pi + 1), tr('다음 장')),
      ]),
    );
  }

  // ── 되돌리기 ──
  _Snap _snap() => _Snap(List.of(_strokes), [for (final i in _items) i.copy()]);

  void _restore(_Snap sn) {
    _strokes
      ..clear()
      ..addAll(sn.s);
    _items
      ..clear()
      ..addAll(sn.i);
    _sel = null;
    _lsel.clear();
    _lbox = null;
    _loff = Offset.zero;
    _lk = 1;
    _ver++;
  }

  void _push(_Snap snap) {
    _dirty = true;
    _undo.add(snap);
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  void _doUndo() {
    if (_undo.isEmpty) return;
    _redo.add(_snap());
    setState(() => _restore(_undo.removeLast()));
  }

  void _doRedo() {
    if (_redo.isEmpty) return;
    _undo.add(_snap());
    setState(() => _restore(_redo.removeLast()));
  }

  Future<void> _clearAll() async {
    if (_empty) return;
    if (!await confirm(context, tr('이 장을 모두 지울까요?'), yes: tr('모두 지우기'))) return;
    _push(_snap());
    _strokes.clear();
    _items.clear();
    _sel = null;
    setState(() => _ver++);
  }

  bool get _empty {
    if (_strokes.isNotEmpty || _items.isNotEmpty) return false;
    for (var i = 0; i < _pages.length; i++) {
      if (i != _pi && !_pages[i].empty) return false;
    }
    return true;
  }

  // ── 좌표 ──
  Offset _toCanvas(Offset p) => (p - _pan) / _scale;

  /// 종이를 놓을 자리 (위 장 표시·아래 펜 꽂이를 피함)
  bool get _phone => _size.width < 600;

  Rect _region() {
    final b = _dockH + MediaQuery.paddingOf(context).bottom;
    // 대표님 12-12: 좁고 답답하지 않게 — 위는 막대 바로 아래부터(장 표시는 종이 위에 뜸), 아래는 펜 꽂이 바로 위까지, 좌우 간격 없음
    // 위 띠(52): 왼쪽 장 표시 · 오른쪽 넣기 도구 — 종이를 가리지 않게 남는 공간을 씀 (대표님 12-12 참고 앱)
    return Rect.fromLTRB(0, 52, _size.width, math.max(53, _size.height - b));
  }

  void _fitPage() {
    final r = _region();
    // 휴대폰은 가로에 꽉 맞추고(세로가 남으면 두 손가락으로 올려 봄), 태블릿은 한 장이 다 보이게
    _fit = math.max(0.2, math.min(r.width / _pw, r.height / _ph));
    _scale = _fit;
    _pan = Offset(r.center.dx - _pw * _fit / 2, r.top + (r.height - _ph * _fit) / 2);
  }

  void _clampPan() {
    final r = _region();
    double ax(double pan, double len, double lo, double hi) => len <= hi - lo ? lo + (hi - lo - len) / 2 : pan.clamp(hi - len, lo).toDouble();
    _pan = Offset(ax(_pan.dx, _pw * _scale, r.left, r.right), ax(_pan.dy, _ph * _scale, r.top, r.bottom));
  }


  bool _isPen(PointerEvent e) => e.kind == ui.PointerDeviceKind.stylus || e.kind == ui.PointerDeviceKind.invertedStylus;

  double _press(PointerEvent e, double prev, Offset prevScreen) {
    if (_isPen(e)) {
      final lo = e.pressureMin, hi = e.pressureMax;
      final p = (hi > lo ? (e.pressure - lo) / (hi - lo) : 0.5).clamp(0.05, 1.0).toDouble();
      return prev * 0.45 + p * 0.55;
    }
    // 손가락·마우스: 빠르게 그으면 가늘게, 천천히 그으면 굵게
    final v = (e.localPosition - prevScreen).distance / _scale;
    final t = (1.0 - (v - 1.5) / 26).clamp(0.2, 1.0).toDouble();
    return prev * 0.72 + t * 0.28;
  }

  // ── 손가락 확대·이동 ──
  void _gReset() {
    _gScale0 = _scale;
    _gPan0 = _pan;
    final ps = _touch.values.toList();
    if (ps.isEmpty) return;
    _gFocal0 = ps.length >= 2 ? (ps[0] + ps[1]) / 2 : ps.first;
    _gDist0 = ps.length >= 2 ? math.max(1.0, (ps[0] - ps[1]).distance) : 1;
  }

  void _gMove(int id, Offset p) {
    _gMoved += (p - _touch[id]!).distance;
    _touch[id] = p;
    final ps = _touch.values.toList();
    if (ps.length >= 2) {
      final f = (ps[0] + ps[1]) / 2;
      final d = math.max(1.0, (ps[0] - ps[1]).distance);
      final s = (_gScale0 * d / _gDist0).clamp(_fit, _fit * 5).toDouble();
      final anchor = (_gFocal0 - _gPan0) / _gScale0; // 처음 잡은 자리(종이 좌표)가 손가락 가운데를 따라옴
      _scale = s;
      _pan = f - anchor * s;
    } else {
      if (_scale <= _fit * 1.001 && _ph * _scale <= _region().height + 1) return; // 확대하지 않았으면 한 손가락으로는 아무것도 안 함
      _pan = _gPan0 + (p - _gFocal0);
    }
    _clampPan();
    setState(() {});
  }

  void _touchDown(int id, Offset p) {
    _touch[id] = p;
    _gStart ??= DateTime.now();
    _gMax = math.max(_gMax, _touch.length);
    _gReset();
  }

  void _touchUp(int id) {
    _touch.remove(id);
    if (_touch.isEmpty) {
      // 두 손가락으로 톡 = 되돌리기
      final st = _gStart;
      if (_gMax == 2 && st != null && DateTime.now().difference(st).inMilliseconds < 280 && _gMoved < 18) _doUndo();
      _gStart = null;
      _gMax = 0;
      _gMoved = 0;
    } else {
      _gReset();
    }
    setState(() {});
  }

  // ── 긋기 ──
  void _down(PointerDownEvent e) {
    if (_editing != null) {
      _endEdit();
      _swallow.add(e.pointer);
      return;
    }
    if (_panel != null) {
      setState(() => _panel = null);
      _swallow.add(e.pointer);
      return;
    }
    // 올가미로 고른 것: 상자 안을 누르면 옮기기, 밖이면 놓기
    if (_lsel.isNotEmpty && _ptr == null && _touch.isEmpty) {
      final q = _toCanvas(e.localPosition);
      if (_lRect.inflate(10 / _scale).contains(q)) {
        _ptr = e.pointer;
        _ptrTouch = false;
        _mode = 'lmove';
        _lFrom = q;
        return;
      }
      setState(_lClear);
      if (!_lasso) {
        _swallow.add(e.pointer);
        return;
      }
    }
    // 고른 글상자·사진: 위를 누르면 옮기기, 밖을 누르면 놓기
    final sel = _sel;
    if (sel != null && _ptr == null && _touch.isEmpty) {
      final q = _toCanvas(e.localPosition);
      if (sel.hit(q)) {
        _ptr = e.pointer;
        _ptrTouch = false;
        _mode = 'move';
        _moveFrom = q;
        _moveSnap = _snap();
        _moved = false;
        _wasSel = true;
        return;
      }
      setState(() => _sel = null);
      _swallow.add(e.pointer);
      return;
    }
    if (_isPen(e) && !_penSeen) {
      _penSeen = true;
      if (_finger) {
        _finger = false; // 펜이 있으면 손가락은 화면 옮기기 (손바닥 무시)
        toast(context, tr('펜을 쓰면 손가락은 화면 옮기기로 바뀌어요'));
      }
      _save();
    }
    final touch = e.kind == ui.PointerDeviceKind.touch;
    if (touch) {
      final busyTouch = _ptr != null && _ptrTouch;
      if (!_finger || _touch.isNotEmpty || busyTouch) {
        if (busyTouch) {
          final young = DateTime.now().difference(_ptrAt).inMilliseconds < 400 || (_live?.pts.length ?? 0) < 25;
          if (!young) {
            _swallow.add(e.pointer); // 길게 쓰는 중 닿은 손 — 무시
            return;
          }
          _dropLive();
        }
        _touchDown(e.pointer, e.localPosition);
        return;
      }
    }
    if (_ptr != null) {
      _swallow.add(e.pointer); // 펜으로 쓰는 중 닿은 손바닥
      return;
    }
    _start(e);
  }

  void _start(PointerDownEvent e) {
    final erase = _erasing || e.kind == ui.PointerDeviceKind.invertedStylus;
    _ptr = e.pointer;
    _ptrTouch = e.kind == ui.PointerDeviceKind.touch;
    _ptrAt = DateTime.now();
    _lastScreen = e.localPosition;
    _lastScreenAtDown = e.localPosition;
    final q = _toCanvas(e.localPosition);
    _lastCanvas = q;
    if (_lasso && !erase) {
      _mode = 'lasso';
      _lpath = [q];
      setState(() => _tick++);
      return;
    }
    if (erase) _ring = q;
    // 글상자·사진 위를 길게 누르면 고르기
    _Item? under;
    for (final it in _items.reversed) {
      if (it.hit(q)) {
        under = it;
        break;
      }
    }
    if (under != null) {
      final id = e.pointer, it = under;
      _hold?.cancel();
      _hold = Timer(const Duration(milliseconds: 420), () {
        if (!mounted || _ptr != id) return;
        if (_mode == 'wipe' && _wiped) _restore(_wipeSnap!);
        _live = null;
        _ring = null;
        _mode = 'move';
        _sel = it;
        _moveFrom = _lastCanvas ?? q;
        _moveSnap = _snap();
        _moved = false;
        _wasSel = false;
        setState(() => _tick++);
      });
    }
    if (erase && _eraseWhole) {
      _mode = 'wipe';
      _wipeSnap = _snap();
      _wiped = false;
      _wipeAt(q, q);
      setState(() {});
      return;
    }
    _mode = 'ink';
    final s = erase ? _Stroke(null, const Color(0xFF000000), _eraseW) : _Stroke(_pen, _col[_pen]!, _wid[_pen]!);
    s.add(_Pt(q, _isPen(e) ? _press(e, 0.5, e.localPosition) : 0.7));
    _formA = q;
    _live = s;
    setState(() => _tick++);
  }

  void _move(PointerMoveEvent e) {
    if (_swallow.contains(e.pointer)) return;
    if (_touch.containsKey(e.pointer)) {
      _gMove(e.pointer, e.localPosition);
      return;
    }
    if (e.pointer != _ptr) return;
    final q = _toCanvas(e.localPosition);
    if (_mode == 'lasso') {
      final lp = _lpath!;
      if ((q - lp.last).distance * _scale > 3) lp.add(q);
      setState(() => _tick++);
      return;
    }
    if (_mode == 'lmove') {
      _loff += q - _lFrom;
      _lFrom = q;
      setState(() => _tick++);
      return;
    }
    if (_mode == 'move') {
      final it = _sel;
      if (it == null) return;
      if (!_moved && (q - _moveFrom).distance * _scale < 4) return;
      it.c += q - _moveFrom;
      _moveFrom = q;
      _moved = true;
      setState(() => _tick++);
      return;
    }
    if (_hold != null && (e.localPosition - _lastScreenAtDown).distance > 8) {
      _hold?.cancel();
      _hold = null;
    }
    if (_ring != null) _ring = q;
    if (_mode == 'wipe') {
      _wipeAt(_lastCanvas ?? q, q);
      _lastCanvas = q;
      setState(() => _tick++);
      return;
    }
    final s = _live;
    if (s == null) return;
    if (_form > 0 && !s.erase) {
      final n = _Stroke(s.pen, s.c, s.w);
      for (final t in _formPts(_form, _formA, q)) {
        n.add(t);
      }
      _live = n;
      setState(() => _tick++);
      return;
    }
    if ((q - s.pts.last.o).distance < 0.6 / _scale) return;
    final p = _press(e, s.pts.last.p, _lastScreen);
    _lastScreen = e.localPosition;
    _lastCanvas = q;
    if (_shaped) return; // 반듯하게 바꾼 뒤에는 그대로
    s.add(_Pt(q, p));
    _armShape();
    setState(() => _tick++);
  }

  void _up(PointerEvent e) {
    if (_swallow.remove(e.pointer)) return;
    if (_touch.containsKey(e.pointer)) {
      _touchUp(e.pointer);
      return;
    }
    if (e.pointer != _ptr) return;
    if (_mode == 'lasso') {
      _lassoPick(_lpath ?? const []);
      _lpath = null;
    } else if (_mode == 'lmove') {
      _lBake();
    } else if (_mode == 'move') {
      if (_moved) {
        _push(_moveSnap!);
      } else if (_wasSel && _sel?.kind == 'text') {
        final it = _sel!;
        WidgetsBinding.instance.addPostFrameCallback((_) => _editText(it));
      }
    } else if (_mode == 'wipe') {
      if (_wiped) _push(_wipeSnap!);
    } else if (_live != null) {
      _push(_snap());
      _strokes.add(_live!);
      _ver++;
    }
    _endPtr();
  }

  void _cancel(PointerCancelEvent e) {
    if (_swallow.remove(e.pointer)) return;
    if (_touch.containsKey(e.pointer)) {
      _touchUp(e.pointer);
      return;
    }
    if (e.pointer == _ptr) _dropLive();
  }

  /// 긋던 것을 없던 일로 (두 번째 손가락이 닿았을 때)
  void _dropLive() {
    if (_mode == 'wipe' && _wiped) _restore(_wipeSnap!);
    if (_mode == 'move' && _moved && _moveSnap != null) _push(_moveSnap!);
    final id = _ptr;
    final wasTouch = _ptrTouch;
    final at = _lastScreen;
    _endPtr();
    if (id != null && wasTouch) _touchDown(id, at);
  }

  void _endPtr() {
    _shapeT?.cancel();
    _shapeT = null;
    _shaped = false;
    _lpath = null;
    _hold?.cancel();
    _hold = null;
    _moveSnap = null;
    _live = null;
    _ptr = null;
    _mode = '';
    _ring = null;
    _wipeSnap = null;
    _wiped = false;
    setState(() => _tick++);
  }

  /// 획 지우개: 지나간 길에 닿은 획을 통째로
  void _wipeAt(Offset a, Offset b) {
    final r = _eraseW / 2;
    final steps = math.max(1, ((b - a).distance / math.max(2.0, r * 0.6)).ceil());
    final probes = [for (var i = 0; i <= steps; i++) Offset.lerp(a, b, i / steps)!];
    final before = _strokes.length;
    _strokes.removeWhere((s) {
      if (s.erase) return false;
      final hit = r + s.w / 2;
      for (final q in probes) {
        if (!s.box.inflate(hit).contains(q)) continue;
        for (final t in s.pts) {
          if ((t.o - q).distance <= hit) return true;
        }
      }
      return false;
    });
    if (_strokes.length != before) {
      _wiped = true;
      _ver++;
    }
  }

  ui.Picture _committed() {
    final old = _pic;
    if (old != null && _picVer == _ver) return old;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final hide = _lsel.toSet();
    for (final s in _strokes) {
      if (!hide.contains(s)) _paintStroke(c, s);
    }
    old?.dispose();
    _pic = rec.endRecording();
    _picVer = _ver;
    return _pic!;
  }

  // ── 저장 · 닫기 ──
  Future<void> _done() async {
    if (_busy) return;
    if (_empty || _size.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _busy = true);
    DrawOut? out;
    try {
      const k = 3.0; // 종이 420 → 그림 1260 픽셀
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.scale(k);
      // 보여 줄 그림은 첫 장 (여러 장이면 오른쪽 아래에 장 수) — 전체는 다시 열면 넘겨 봄
      final data = _toData();
      final first = _pages.first;
      _paintPaper(c, _pageRect.size, _paper, _paperC, 1);
      for (final it in first.i) {
        _paintItem(c, it);
      }
      c.saveLayer(_pageRect, Paint());
      for (final s in first.s) {
        _paintStroke(c, s);
      }
      c.restore();
      if (_pages.length > 1) {
        final tp = TextPainter(text: TextSpan(text: '1 / ${_pages.length}', style: const TextStyle(fontFamily: 'Pretendard', fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF))), textDirection: TextDirection.ltr)..layout();
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(_pw - tp.width - 40, _ph - 46, tp.width + 24, 30), const Radius.circular(15));
        c.drawRRect(r, Paint()..color = const Color(0xD91B2437));
        tp.paint(c, Offset(r.left + 12, r.top + (30 - tp.height) / 2));
      }
      final img = await rec.endRecording().toImage((_pw * k).round(), (_ph * k).round());
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      if (bd != null) out = DrawOut(bd.buffer.asUint8List(), data);
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, out);
  }

  Future<void> _close() async {
    if (_empty || !_dirty) {
      Navigator.pop(context);
      return;
    }
    if (await confirm(context, tr('저장하지 않고 닫을까요?'), yes: tr('닫기')) && mounted) Navigator.pop(context);
  }

  // ── 도구 고르기 ──
  void _tapPen(Pen p) {
    setState(() {
      if (_lasso || _lsel.isNotEmpty) {
        _lClear();
        _lasso = false;
      }
      if (_pen == p && !_erasing) {
        _panel = _panel == 'pen' ? null : 'pen';
      } else {
        _pen = p;
        _erasing = false;
        if (_panel != null) _panel = 'pen';
      }
    });
    _save();
  }

  void _tapEraser() {
    setState(() {
      if (_lasso || _lsel.isNotEmpty) {
        _lClear();
        _lasso = false;
      }
      if (_erasing) {
        _panel = _panel == 'erase' ? null : 'erase';
      } else {
        _erasing = true;
        if (_panel != null) _panel = 'erase';
      }
    });
  }

  void _setColor(Color c) {
    setState(() {
      _col[_pen] = c;
      _recent.remove(c.toARGB32());
      _recent.insert(0, c.toARGB32());
      if (_recent.length > 8) _recent.removeLast();
    });
    _save();
  }

  void _demo() {
    if (_demoDone || _size.isEmpty) return;
    _demoDone = true;
    const w = _pw;
    final pens = [Pen.fountain, Pen.ball, Pen.pencil, Pen.brush];
    final cols = [const Color(0xFF1B2437), const Color(0xFF2F6FDE), const Color(0xFF4A5160), const Color(0xFFD64545)];
    for (var i = 0; i < pens.length; i++) {
      final s = _Stroke(pens[i], cols[i], _wid[pens[i]]!);
      final y0 = 110.0 + i * 78;
      for (var x = 34.0; x < w - 40; x += 3) {
        s.add(_Pt(Offset(x, y0 + math.sin(x / 21) * 15 + math.sin(x / 7) * 3), 0.5 + 0.5 * math.sin(x / 37)));
      }
      _strokes.add(s);
    }
    final m = _Stroke(Pen.marker, Color(_defC[Pen.marker]!), 20);
    for (var x = 30.0; x < w * 0.7; x += 4) {
      m.add(_Pt(Offset(x, 188 + math.sin(x / 60) * 3), 1));
    }
    _strokes.add(m);
    final t = _Item('text', Offset(w * 0.62, 470), r: -0.08, text: '오늘 할 일\n천천히, 하나씩', fs: 20, box: 2);
    _items.add(t);
    if (widget.demo == 'sel') _sel = t;
    if (widget.demo == 'text') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _editText(t);
        setState(() => _bar = 'font');
      });
    }
    if (widget.demo == 'pages') {
      _stash();
      _pages.add(_Page.empty());
      _pages.add(_Page.empty());
      _pi = 1;
      _unstash();
    }
    if (widget.demo == 'lasso') {
      _lasso = true;
      _lassoPick([const Offset(10, 70), Offset(w * 0.6, 70), Offset(w * 0.6, 240), const Offset(10, 240)]);
    }
    setState(() => _ver++);
  }

  // ── 그리기 ──
  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (did) return;
        if (_editing != null) {
          _endEdit();
          return;
        }
        if (_panel != null) {
          setState(() => _panel = null);
          return;
        }
        _close();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: _desk,
        body: Column(children: [
          // 위 막대
          Container(
            padding: EdgeInsets.only(top: pad.top),
            decoration: const BoxDecoration(color: _surface, border: Border(bottom: BorderSide(color: _rule, width: 1))),
            child: SizedBox(
              height: 52,
              child: Row(children: [
                const SizedBox(width: 4),
                _TopBtn(Icons.close_rounded, tr('닫기'), _close),
                const Spacer(),
                _TopBtn(Icons.undo_rounded, tr('되돌리기'), _undo.isEmpty ? null : _doUndo),
                _TopBtn(Icons.redo_rounded, tr('다시하기'), _redo.isEmpty ? null : _doRedo),
                const Spacer(),
                _TopBtn(Icons.tune_rounded, tr('설정'), _openPaper),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: _done,
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(10)),
                    child: Text(_busy ? tr('저장 중') : tr('완료'), textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF))),
                  ),
                ),
                const SizedBox(width: 12),
              ]),
            ),
          ),
          // 종이
          Expanded(
            child: LayoutBuilder(builder: (ctx, box) {
              final sz = Size(box.maxWidth, box.maxHeight);
              if (sz != _size || _needFit) {
                _size = sz;
                _fitPage();
                _needFit = false;
              }
              final kb = MediaQuery.viewInsetsOf(context).bottom;
              if (_editing != null) _liftForEdit(kb);
              if (widget.demo != null && !_demoDone) WidgetsBinding.instance.addPostFrameCallback((_) => _demo());
              return Stack(key: _stackKey, children: [
                Positioned.fill(child: CustomPaint(painter: _PaperPainter(_paper, _paperC, _scale, _pan, page: true))),
                Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ItemsPainter(_items, _sel, _scale, _pan, _tick, _editing)))),
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _up,
                    onPointerCancel: _cancel,
                    child: RepaintBoundary(child: CustomPaint(painter: _InkPainter(_committed(), _live, _scale, _pan, _ring, _eraseW / 2, _tick, lsel: _lsel, lbox: _lbox, loff: _loff, lk: _lk, lasso: _lpath), size: Size.infinite)),
                  ),
                ),
                if (_editing != null) _inPlace(),
                ..._handles(),
                if (_empty && _live == null)
                  IgnorePointer(
                    child: Align(
                      alignment: const Alignment(0, -0.25),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(tr('펜을 골라 마음대로 써 보세요'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: _sub, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text(tr('두 손가락으로 확대·이동 · 두 손가락 톡 = 되돌리기'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFFA4AAB5), fontWeight: FontWeight.w300)),
                      ]),
                    ),
                  ),
                Positioned(top: 9, left: 10, child: _pagePill()),
                Positioned(top: 9, right: 10, child: _insertBar()),
                if (_scale > _fit * 1.01)
                  Positioned(
                    top: 60,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _fitPage();
                        }),
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(color: const Color(0xE61B2437), borderRadius: BorderRadius.circular(14)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('${(_scale / _fit * 100).round()}%', textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF))),
                            const SizedBox(width: 6),
                            Text(tr('원래 크기'), textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 11.5, color: Color(0xCCFFFFFF))),
                          ]),
                        ),
                      ),
                    ),
                  ),
                // 펜 설정 창
                if (_panel != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: _dockH + pad.bottom + 8,
                    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: _panel == 'erase' ? _erasePanel() : _panel == 'add' ? _addPanel() : _penPanel())),
                  ),
                // 펜 꽂이
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _editing == null ? _dock(pad.bottom) : const SizedBox.shrink(),
                ),
                if (_editing != null)
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: math.max(kb, pad.bottom) + 10,
                    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: _textBar(kb))),
                  ),
              ]);
            }),
          ),
        ]),
      ),
    );
  }

  /// 펜 꽂이 — 화면 아래 띠에 펜이 꽂혀 있고, 고른 펜은 커지며 쑥 올라옴 (대표님 12-12)
  Widget _dock(double bottomPad) => Container(
        height: _dockH + bottomPad,
        padding: EdgeInsets.only(bottom: bottomPad),
        decoration: const BoxDecoration(color: _surface, border: Border(top: BorderSide(color: _rule, width: 1))),
        child: LayoutBuilder(builder: (c, box) {
          // 9칸(펜 5 · 지우개 · 올가미 · 종이 · 색)이 340px 에서도 한 줄에
          final sw = ((box.maxWidth - 24) / 9).clamp(34.0, 52.0).toDouble();
          return Center(
            child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final p in Pen.values) _PenSlot(p, _col[p]!, !_erasing && !_lasso && _pen == p, () => _tapPen(p), w: sw),
              _PenSlot(null, const Color(0xFFF2A7B5), _erasing, _tapEraser, w: sw),
              _LassoSlot(_lasso, _tapLasso, w: sw),
              _PaperSlot(_paper, _paperC, _openPaper, w: sw),
              GestureDetector(
                onTap: () => setState(() {
                  _erasing = false;
                  if (_lasso || _lsel.isNotEmpty) {
                    _lClear();
                    _lasso = false;
                  }
                  _panel = _panel == 'pen' ? null : 'pen';
                }),
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: sw,
                  height: _dockH,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 32,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x401B2437), width: 1)),
                      child: Container(decoration: BoxDecoration(color: _col[_pen], shape: BoxShape.circle, border: Border.all(color: const Color(0x1A1B2437), width: 1))),
                    ),
                  ),
                ),
              ),
            ]),
          );
        }),
      );

  Widget _panelBox(List<Widget> children) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _rule, width: 1),
          boxShadow: const [BoxShadow(color: Color(0x1A1B2437), blurRadius: 22)],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _slider(double t, ValueChanged<double> on) => SliderTheme(
        data: SliderThemeData(
          trackHeight: 2,
          activeTrackColor: _ink,
          inactiveTrackColor: const Color(0x261B2437),
          thumbColor: _ink,
          overlayColor: const Color(0x141B2437),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8, elevation: 0, pressedElevation: 0),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
          trackShape: const RoundedRectSliderTrackShape(),
        ),
        child: SizedBox(height: 30, child: Slider(value: t.clamp(0.0, 1.0).toDouble(), onChanged: on, onChangeEnd: (_) => _save())),
      );

  Widget _penPanel() {
    final pen = _pen;
    final (lo, hi) = _wRange(pen);
    final w = _wid[pen]!;
    final col = _col[pen]!;
    final colors = pen == Pen.marker ? _lites : _inks;
    return _panelBox([
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(_penName(pen), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: _ink, letterSpacing: -0.4)),
        const SizedBox(width: 8),
        Padding(padding: const EdgeInsets.only(bottom: 1.5), child: Text('${tr('굵기')} ${w.toStringAsFixed(1)}', style: const TextStyle(fontSize: 12, color: _sub, fontWeight: FontWeight.w300))),
      ]),
      const SizedBox(height: 6),
      // 미리 보기: 실제 펜으로 그은 물결
      Container(
        height: 46,
        decoration: BoxDecoration(color: _paperC, borderRadius: BorderRadius.circular(9), border: Border.all(color: const Color(0x141B2437), width: 1)),
        child: ClipRRect(borderRadius: BorderRadius.circular(9), child: CustomPaint(painter: _Sample(pen, col, w), size: Size.infinite)),
      ),
      const SizedBox(height: 4),
      _slider((w - lo) / (hi - lo), (t) => setState(() => _wid[pen] = lo + (hi - lo) * t)),
      // 선 모양: 손으로 · 직선 · 정원 · 정사각형
      Row(children: [
        for (final f in const [0, 1, 2, 3])
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _form = f);
                _save();
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(color: _form == f ? const Color(0x1A2F6FDE) : const Color(0x00000000), borderRadius: BorderRadius.circular(18)),
                child: Center(
                  child: f == 1
                      ? Transform.rotate(angle: -0.8, child: Icon(Icons.remove_rounded, size: 24, color: _form == f ? const Color(0xFF2F6FDE) : _ink))
                      : Icon(const [Icons.gesture_rounded, Icons.remove_rounded, Icons.circle_outlined, Icons.crop_square_rounded][f], size: 21, color: _form == f ? const Color(0xFF2F6FDE) : _ink),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (c, box) {
        const gap = 7.0;
        final d = ((box.maxWidth - gap * 8) / 9 - 0.5).floorToDouble().clamp(20.0, 30.0).toDouble();
        Widget sw(int v) => _Swatch(Color(v), d, col.toARGB32() == v, () => _setColor(Color(v)));
        final rec = [for (final v in _recent) if (!colors.contains(v)) v].take(6).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: gap, runSpacing: gap, children: [for (final v in colors) sw(v)]),
          const SizedBox(height: 10),
          Row(children: [
            _Swatch(null, d, false, () async {
              final c = await _pickColor(context, col);
              if (c != null) _setColor(c);
            }),
            const SizedBox(width: 8),
            if (rec.isEmpty) Text(tr('직접 고르기'), style: const TextStyle(fontSize: 12, color: _sub)),
            if (rec.isNotEmpty) ...[
              Container(width: 1, height: d * 0.7, color: _rule),
              const SizedBox(width: 8),
              for (final v in rec) Padding(padding: const EdgeInsets.only(right: gap), child: sw(v)),
            ],
          ]),
        ]);
      }),
    ]);
  }

  Widget _erasePanel() {
    Widget opt(bool whole, String name, String sub) {
      final on = _eraseWhole == whole;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            setState(() => _eraseWhole = whole);
            _save();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: on ? const Color(0x0F1B2437) : _surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: on ? _ink : const Color(0x261B2437), width: 1),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: TextStyle(fontSize: 13.5, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: _ink)),
              const SizedBox(height: 1),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _sub, fontWeight: FontWeight.w300)),
            ]),
          ),
        ),
      );
    }

    return _panelBox([
      Row(children: [
        Text(tr('지우개'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: _ink, letterSpacing: -0.4)),
        const Spacer(),
        GestureDetector(
          onTap: _clearAll,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(tr('모두 지우기'), style: TextStyle(fontSize: 12.5, color: _strokes.isEmpty ? const Color(0x661B2437) : const Color(0xFFD64545), fontWeight: FontWeight.w600))),
        ),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        opt(true, tr('획 지우개'), tr('닿은 획을 통째로')),
        const SizedBox(width: 8),
        opt(false, tr('부분 지우개'), tr('문지른 곳만')),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Text(tr('크기'), style: const TextStyle(fontSize: 12, color: _sub)),
        Expanded(child: _slider((_eraseW - 8) / 52, (t) => setState(() => _eraseW = 8 + 52 * t))),
        SizedBox(width: 34, child: Center(child: Container(width: (_eraseW / 2).clamp(6.0, 30.0).toDouble(), height: (_eraseW / 2).clamp(6.0, 30.0).toDouble(), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x801B2437), width: 1))))),
      ]),
    ]);
  }

  /// 다 긋고 펜을 잠깐 멈추고 있으면 반듯한 모양으로
  void _armShape() {
    _shapeT?.cancel();
    if (!_shapeOn || _form > 0 || _live == null || _live!.erase || _live!.pen == Pen.brush) return;
    _shapeT = Timer(const Duration(milliseconds: 550), () {
      final s = _live;
      if (!mounted || s == null || _mode != 'ink') return;
      final sh = _shapeOf(s.pts);
      if (sh == null) return;
      final n = _Stroke(s.pen, s.c, s.w);
      for (final t in sh) {
        n.add(t);
      }
      _shaped = true;
      setState(() {
        _live = n;
        _tick++;
      });
    });
  }

  // ── 올가미 ──
  Rect get _lRect {
    final b = _lbox!;
    return Rect.fromLTWH(b.left + _loff.dx, b.top + _loff.dy, b.width * _lk, b.height * _lk);
  }

  void _lassoPick(List<Offset> poly) {
    _lsel.clear();
    _lbox = null;
    if (poly.length < 3) return;
    for (final s in _strokes) {
      if (s.erase || s.pts.isEmpty) continue;
      var n = 0;
      for (final t in s.pts) {
        if (_inPoly(t.o, poly)) n++;
      }
      if (n / s.pts.length >= 0.5) {
        _lsel.add(s);
        final b = s.box.inflate(s.w / 2);
        _lbox = _lbox == null ? b : _lbox!.expandToInclude(b);
      }
    }
    _loff = Offset.zero;
    _lk = 1;
    _ver++;
  }

  /// 옮기거나 키운 것을 획에 그대로 굳힘
  void _lBake() {
    final b = _lbox;
    if (b == null || (_loff == Offset.zero && _lk == 1)) return;
    _push(_snap());
    final out = <_Stroke>[];
    for (final s in _lsel) {
      final n = _Stroke(s.pen, s.c, s.w * _lk);
      for (final t in s.pts) {
        n.add(_Pt(Offset(b.left + _loff.dx + (t.o.dx - b.left) * _lk, b.top + _loff.dy + (t.o.dy - b.top) * _lk), t.p));
      }
      final i = _strokes.indexOf(s);
      if (i >= 0) _strokes[i] = n;
      out.add(n);
    }
    _lsel
      ..clear()
      ..addAll(out);
    _lbox = _lRect;
    _loff = Offset.zero;
    _lk = 1;
    _ver++;
  }

  void _lClear() {
    _lBake();
    _lsel.clear();
    _lbox = null;
    _ver++;
  }

  void _lDelete() {
    if (_lsel.isEmpty) return;
    _lBake();
    _push(_snap());
    final gone = _lsel.toSet();
    _strokes.removeWhere(gone.contains);
    setState(() {
      _lsel.clear();
      _lbox = null;
      _ver++;
    });
  }

  void _lCopy() {
    if (_lsel.isEmpty) return;
    _lBake();
    _push(_snap());
    const d = Offset(24, 24);
    final out = <_Stroke>[];
    for (final s in _lsel) {
      final n = _Stroke(s.pen, s.c, s.w);
      for (final t in s.pts) {
        n.add(_Pt(t.o + d, t.p));
      }
      _strokes.add(n);
      out.add(n);
    }
    setState(() {
      _lsel
        ..clear()
        ..addAll(out);
      _lbox = _lbox!.shift(d);
      _ver++;
    });
  }

  /// 고른 획을 지금 펜 색으로
  void _lPaint() {
    if (_lsel.isEmpty) return;
    _lBake();
    _push(_snap());
    final c = _col[_pen]!;
    final out = <_Stroke>[];
    for (final s in _lsel) {
      final n = _Stroke(s.pen, s.pen == Pen.marker ? s.c : c, s.w);
      for (final t in s.pts) {
        n.add(t);
      }
      final i = _strokes.indexOf(s);
      if (i >= 0) _strokes[i] = n;
      out.add(n);
    }
    setState(() {
      _lsel
        ..clear()
        ..addAll(out);
      _ver++;
    });
  }

  void _tapLasso() {
    setState(() {
      _lasso = true;
      _erasing = false;
      _panel = null;
      _sel = null;
    });
  }

  // ── 글상자 · 사진 넣기 ──
  Offset get _spot => _toCanvas(_region().center).translate(0, -40);

  // ── 글상자: 종이 위에서 바로 쓰기 (대표님 12-12 — 창이 종이를 가리지 않게, 꾸미기 줄은 펜 꽂이 자리에) ──
  _Item? _editing;
  bool _editNew = false;
  _Snap? _editBefore;
  String _editOld = '';
  Offset? _panSaved;
  String _bar = ''; // 펼친 줄: color · font · size · box · align
  final _tc = TextEditingController();
  final _tf = FocusNode();

  void _addText() {
    final before = _snap();
    final it = _Item('text', _spot, s: 1 / _scale, bw: 200, align: 0);
    setState(() {
      _panel = null;
      _items.add(it);
    });
    _beginEdit(it, isNew: true, before: before);
  }

  void _editText(_Item it) => _beginEdit(it);

  void _beginEdit(_Item it, {bool isNew = false, _Snap? before}) {
    if (_editing != null) _endEdit();
    _editBefore = before ?? _snap();
    _editOld = '${it.text}|${it.color.toARGB32()}|${it.fs}|${it.font}|${it.bold}${it.italic}${it.under}|${it.align}|${it.box}|${it.boxC.toARGB32()}';
    _tc.text = it.text;
    setState(() {
      _editing = it;
      _editNew = isNew;
      _sel = it;
      _panel = null;
      _bar = '';
      _panSaved = _pan;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _tf.requestFocus());
  }

  void _endEdit() {
    final it = _editing;
    if (it == null) return;
    _tf.unfocus();
    final now = '${it.text}|${it.color.toARGB32()}|${it.fs}|${it.font}|${it.bold}${it.italic}${it.under}|${it.align}|${it.box}|${it.boxC.toARGB32()}';
    setState(() {
      if (it.text.trim().isEmpty) {
        _items.remove(it);
        _sel = null;
        if (!_editNew) _push(_editBefore!);
      } else if (_editNew || now != _editOld) {
        _push(_editBefore!);
      }
      _editing = null;
      if (_panSaved != null) _pan = _panSaved!;
      _panSaved = null;
      _bar = '';
      _ver++;
    });
  }

  /// 글을 쓰는 동안 글상자가 자판·꾸미기 줄에 가리지 않게 종이를 살짝 올림
  void _liftForEdit(double kb) {
    final it = _editing, base = _panSaved;
    if (it == null || base == null) return;
    final bottom = (it.c.dy + it.base.height / 2 * it.s) * _scale + base.dy;
    final limit = _size.height - kb - 210;
    _pan = Offset(base.dx, base.dy + math.min(0.0, limit - bottom));
  }

  /// 글상자 자리에서 바로 쓰는 칸 (돌림·크기 그대로)
  Widget _inPlace() {
    final it = _editing!;
    final b = it.base;
    final sc = it.c * _scale + _pan;
    return Positioned(
      left: sc.dx - b.width / 2,
      top: sc.dy - b.height / 2,
      width: b.width,
      height: b.height,
      child: Transform.rotate(
        angle: it.r,
        child: Transform.scale(
          scale: it.s * _scale,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: it.pad, vertical: it.pad * 0.8),
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              // 글 칸은 커서 자리만큼 살짝 넓게 — 그림과 똑같은 곳에서 줄이 바뀌게
              minWidth: b.width - it.pad * 2 + 4,
              maxWidth: b.width - it.pad * 2 + 4,
              // 앱 글자 크기 배율이 글 칸에만 붙지 않게 (그림과 같은 크기로)
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                child: TextField(
                controller: _tc,
                focusNode: _tf,
                maxLines: null,
                textAlign: it.talign,
                style: it.style(),
                cursorColor: const Color(0xFF2F6FDE),
                cursorWidth: 1.5,
                onChanged: (v) => setState(() {
                  it.text = v;
                  _tick++;
                }),
                decoration: const InputDecoration.collapsed(hintText: ''),
              )),
            ),
          ),
        ),
      ),
    );
  }

  Widget _textBar(double kb) {
    final it = _editing!;
    Widget tog(bool on, Widget child, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? const Color(0x1A2F6FDE) : const Color(0x00000000), borderRadius: BorderRadius.circular(9)),
            child: child,
          ),
        );
    Color tint(bool on) => on ? const Color(0xFF2F6FDE) : _ink;
    void up(VoidCallback f) => setState(() {
          f();
          _tick++;
        });
    void bar(String b) => setState(() => _bar = _bar == b ? '' : b);

    Widget? sub;
    switch (_bar) {
      case 'color':
        sub = Row(children: [for (final v in _inks.take(17)) Padding(padding: const EdgeInsets.only(right: 6), child: _Swatch(Color(v), 30, it.color.toARGB32() == v, () => up(() => it.color = Color(v))))]);
      case 'font':
        sub = Row(children: [
          for (final f in kPens)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onTap: () => up(() => it.font = f.$1),
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: it.font == f.$1 ? const Color(0x1A2F6FDE) : _surface, borderRadius: BorderRadius.circular(9), border: Border.all(color: it.font == f.$1 ? const Color(0xFF2F6FDE) : const Color(0x261B2437), width: 1)),
                  child: Text(tr(f.$2), style: TextStyle(fontFamily: f.$3 ?? 'Pretendard', fontSize: 14 * f.$4, color: _ink)),
                ),
              ),
            ),
        ]);
      case 'size':
        sub = Row(children: [
          for (final z in const [14.0, 16.0, 18.0, 20.0, 24.0, 28.0, 32.0, 40.0, 48.0])
            tog(it.fs.round() == z.round(), Text('${z.round()}', style: TextStyle(fontSize: 14, color: tint(it.fs.round() == z.round()), fontWeight: it.fs.round() == z.round() ? FontWeight.w700 : FontWeight.w400)), () => up(() => it.fs = z)),
        ]);
      case 'box':
        sub = Row(children: [
          tog(it.box == 0, Icon(Icons.format_color_reset_outlined, size: 20, color: tint(it.box == 0)), () => up(() => it.box = 0)),
          tog(it.box == 1, Icon(Icons.crop_din_rounded, size: 21, color: tint(it.box == 1)), () => up(() => it.box = 1)),
          Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 6), color: _rule),
          for (final v in const [0xFFFFF1B8, 0xFFFFDCE3, 0xFFDCEBFF, 0xFFDDF5E4, 0xFFEDE3FF, 0xFFFFE6CC, 0xFFF1F2F5])
            Padding(padding: const EdgeInsets.only(right: 6), child: _Swatch(Color(v), 30, it.box == 2 && it.boxC.toARGB32() == v, () => up(() {
                  it.box = 2;
                  it.boxC = Color(v);
                }))),
        ]);
      case 'align':
        sub = Row(children: [
          for (final a in const [0, 1, 2]) tog(it.align == a, Icon(const [Icons.format_align_left_rounded, Icons.format_align_center_rounded, Icons.format_align_right_rounded][a], size: 21, color: tint(it.align == a)), () => up(() => it.align = a)),
        ]);
    }

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _rule, width: 1),
        boxShadow: const [BoxShadow(color: Color(0x1A1B2437), blurRadius: 20)],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (sub != null)
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _rule, width: 1))),
            child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Center(child: sub)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: Row(children: [
            Expanded(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              tog(it.bold, Icon(Icons.format_bold_rounded, size: 22, color: tint(it.bold)), () => up(() => it.bold = !it.bold)),
              tog(it.italic, Icon(Icons.format_italic_rounded, size: 22, color: tint(it.italic)), () => up(() => it.italic = !it.italic)),
              tog(it.under, Icon(Icons.format_underlined_rounded, size: 22, color: tint(it.under)), () => up(() => it.under = !it.under)),
              tog(_bar == 'color', Column(mainAxisSize: MainAxisSize.min, children: [
                Text('A', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: tint(_bar == 'color'), height: 1)),
                Container(width: 18, height: 3, margin: const EdgeInsets.only(top: 2), color: it.color),
              ]), () => bar('color')),
              tog(_bar == 'font', Text('F', style: TextStyle(fontSize: 18, color: tint(_bar == 'font'))), () => bar('font')),
              tog(_bar == 'box', Icon(Icons.text_fields_rounded, size: 21, color: tint(_bar == 'box')), () => bar('box')),
              tog(_bar == 'align', Icon(const [Icons.format_align_left_rounded, Icons.format_align_center_rounded, Icons.format_align_right_rounded][it.align.clamp(0, 2)], size: 21, color: tint(_bar == 'align')), () => bar('align')),
              GestureDetector(
                onTap: () => bar('size'),
                child: Container(
                  height: 34,
                  margin: const EdgeInsets.only(left: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: _bar == 'size' ? const Color(0x1A2F6FDE) : const Color(0x0D1B2437), borderRadius: BorderRadius.circular(17)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('${it.fs.round()}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: tint(_bar == 'size'))),
                    Icon(_bar == 'size' ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded, size: 20, color: tint(_bar == 'size')),
                  ]),
                ),
              ),
            ]),
          )),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: _endEdit,
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 21, color: Color(0xFFFFFFFF)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Future<void> _addPhoto() async {
    setState(() => _panel = null);
    final b = await pickPhoto(context);
    if (b == null || !mounted) return;
    try {
      final f = await (await ui.instantiateImageCodec(b)).getNextFrame();
      final it = _Item('photo', _spot, s: 1 / _scale, b64: base64Encode(b), img: f.image);
      _push(_snap());
      setState(() {
        _items.add(it);
        _sel = it;
      });
    } catch (_) {
      if (mounted) toast(context, tr('사진을 열지 못했어요'));
    }
  }

  void _dropSel() {
    final it = _sel;
    if (it == null) return;
    if (identical(_editing, it)) {
      _tf.unfocus();
      _editing = null;
      if (_panSaved != null) _pan = _panSaved!;
      _panSaved = null;
      if (_editNew) {
        setState(() {
          _items.remove(it);
          _sel = null;
        });
        return;
      }
    }
    _push(_snap());
    setState(() {
      _items.remove(it);
      _sel = null;
    });
  }

  void _toFront() {
    final it = _sel;
    if (it == null || _items.last == it) return;
    _push(_snap());
    setState(() {
      _items
        ..remove(it)
        ..add(it);
    });
  }

  Offset _local(Offset global) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global) ?? global;
  }

  Widget _addPanel() {
    Widget tile(IconData i, String name, String sub, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
              decoration: BoxDecoration(color: const Color(0x081B2437), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0x1F1B2437), width: 1)),
              child: Row(children: [
                Icon(i, size: 24, color: _ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _sub, fontWeight: FontWeight.w300)),
                  ]),
                ),
              ]),
            ),
          ),
        );
    return _panelBox([
      Text(tr('넣기'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: _ink, letterSpacing: -0.4)),
      const SizedBox(height: 10),
      Row(children: [
        tile(Icons.text_fields_rounded, tr('글상자'), tr('글자를 올려 놓기'), _addText),
        const SizedBox(width: 8),
        tile(Icons.add_photo_alternate_outlined, tr('사진'), tr('앨범·카메라'), _addPhoto),
      ]),
      const SizedBox(height: 8),
      Text(tr('넣은 것은 길게 눌러 다시 고르고, 끌어서 옮겨요'), style: const TextStyle(fontSize: 11.5, color: _sub, fontWeight: FontWeight.w300)),
    ]);
  }

  /// 고른 글상자·사진 둘레의 단추 (지우기 · 맨 앞으로 · 돌리고 키우기)
  List<Widget> _handles() {
    Offset scr(Offset q) => q * _scale + _pan;
    if (_lsel.isNotEmpty && _lbox != null && _mode != 'lmove') {
      final r = _lRect;
      final pad = 8 / _scale;
      Widget k(Offset at, IconData icon, {VoidCallback? onTap, GestureDragStartCallback? onStart, GestureDragUpdateCallback? onUpdate, GestureDragEndCallback? onEnd}) {
        final r0 = scr(at);
        final p = Offset(r0.dx.clamp(18.0, math.max(18.0, _size.width - 18)).toDouble(), r0.dy.clamp(18.0, math.max(18.0, _size.height - 18)).toDouble()); // 화면 밖으로 나가지 않게
        return Positioned(
          left: p.dx - 16,
          top: p.dy - 16,
          child: GestureDetector(
            onTap: onTap,
            onPanStart: onStart,
            onPanUpdate: onUpdate,
            onPanEnd: onEnd,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: _surface, shape: BoxShape.circle, border: Border.all(color: const Color(0x332F6FDE), width: 1), boxShadow: const [BoxShadow(color: Color(0x1A1B2437), blurRadius: 8)]),
              child: Icon(icon, size: 16, color: const Color(0xFF2F6FDE)),
            ),
          ),
        );
      }

      return [
        k(r.topLeft - Offset(pad, pad), Icons.close_rounded, onTap: _lDelete),
        k(Offset(r.center.dx - 20 / _scale, r.top - pad), Icons.content_copy_rounded, onTap: _lCopy),
        k(Offset(r.center.dx + 20 / _scale, r.top - pad), Icons.format_color_fill_rounded, onTap: _lPaint),
        k(
          r.bottomRight + Offset(pad, pad),
          Icons.open_in_full_rounded,
          onStart: (d) {
            _lk0 = _lk;
            _ld0 = math.max(1.0, (_local(d.globalPosition) - scr(r.topLeft)).distance);
          },
          onUpdate: (d) {
            final v = (_local(d.globalPosition) - scr(_lRect.topLeft)).distance;
            setState(() => _lk = (_lk0 * v / _ld0).clamp(0.2, 6.0).toDouble());
          },
          onEnd: (_) => setState(_lBake),
        ),
      ];
    }
    final it = _sel;
    if (it == null) return const [];
    Widget knob(Offset at, IconData icon, {VoidCallback? onTap, GestureDragStartCallback? onStart, GestureDragUpdateCallback? onUpdate}) {
      final r0 = scr(at);
      final p = Offset(r0.dx.clamp(18.0, math.max(18.0, _size.width - 18)).toDouble(), r0.dy.clamp(18.0, math.max(18.0, _size.height - 18)).toDouble());
      return Positioned(
        left: p.dx - 16,
        top: p.dy - 16,
        child: GestureDetector(
          onTap: onTap,
          onPanStart: onStart,
          onPanUpdate: onUpdate,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: _surface, shape: BoxShape.circle, border: Border.all(color: const Color(0x332F6FDE), width: 1), boxShadow: const [BoxShadow(color: Color(0x1A1B2437), blurRadius: 8)]),
            child: Icon(icon, size: 16, color: const Color(0xFF2F6FDE)),
          ),
        ),
      );
    }

    return [
      knob(it.corner(-1, -1), Icons.close_rounded, onTap: _dropSel),
      if (_editing == null) knob(it.corner(1, -1), it.kind == 'text' ? Icons.edit_outlined : Icons.flip_to_front_rounded, onTap: it.kind == 'text' ? () => _editText(it) : _toFront),
      if (it.kind == 'text')
        knob(
          it.corner(1, 0),
          Icons.swap_horiz_rounded,
          onStart: (_) {
            if (_editing == null) _push(_snap());
          },
          onUpdate: (d) {
            // 손가락 자리를 글상자 가로축으로 돌려 재서 폭을 정함 (가운데 기준)
            final q = _toCanvas(_local(d.globalPosition)) - it.c;
            final cs = math.cos(-it.r), sn = math.sin(-it.r);
            final lx = (q.dx * cs - q.dy * sn) / it.s;
            setState(() {
              it.bw = math.max(40.0, lx * 2 - it.pad * 2 - 14);
              _tick++;
            });
          },
        ),
      knob(
        it.corner(1, 1),
        Icons.open_in_full_rounded,
        onStart: (d) {
          _push(_snap());
          _rs0 = it.s;
          _rr0 = it.r;
          _rv0 = _local(d.globalPosition) - scr(it.c);
        },
        onUpdate: (d) {
          final v = _local(d.globalPosition) - scr(it.c);
          if (_rv0.distance < 1) return;
          setState(() {
            it.s = (_rs0 * v.distance / _rv0.distance).clamp(0.2, 8.0).toDouble();
            var nr = _rr0 + (v.direction - _rv0.direction);
            // 반듯한 각도 가까이면 붙임
            const snap = math.pi / 2;
            final near = (nr / snap).roundToDouble() * snap;
            if ((nr - near).abs() < 0.06) nr = near;
            it.r = nr;
          });
        },
      ),
    ];
  }

  // ── 종이·쓰기 설정 ──
  Future<void> _openPaper() async {
    setState(() => _panel = null);
    await openSheet<void>(
      context,
      StatefulBuilder(builder: (c, set) {
        void up(VoidCallback f) {
          setState(f);
          set(() {});
          _save();
        }

        return SheetBody(title: tr('종이'), children: [
          LayoutBuilder(builder: (lc, box) {
            const gap = 10.0;
            final cols = box.maxWidth > 480 ? 6 : 4;
            final tw = (box.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(spacing: gap, runSpacing: 12, children: [
              for (final k in _papers)
                GestureDetector(
                  onTap: () => up(() => _paper = k),
                  child: SizedBox(
                    width: tw,
                    child: Column(children: [
                      AspectRatio(
                        aspectRatio: _pw / _ph,
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: _paper == k ? const Color(0xFF2F6FDE) : const Color(0x261B2437), width: 1)),
                          clipBehavior: Clip.antiAlias,
                          child: CustomPaint(painter: _PaperPainter(k, _paperC, 1, Offset.zero, thumb: true)),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(_paperName(k), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: _paper == k ? const Color(0xFF2F6FDE) : kSub, fontWeight: _paper == k ? FontWeight.w700 : FontWeight.w400)),
                    ]),
                  ),
                ),
            ]);
          }),
          const SizedBox(height: 18),
          Text(tr('종이 색'), style: TextStyle(fontSize: 13, color: kSub, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 0, runSpacing: 8, children: [
            for (final v in _paperColors)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _Swatch(Color(v), 32, _paperC.toARGB32() == v, () => up(() => _paperC = Color(v))),
              ),
          ]),
          const SizedBox(height: 18),
          Container(height: 1, color: kLine),
          GestureDetector(
            onTap: () => up(() => _finger = !_finger),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('손가락으로도 쓰기'), style: TextStyle(fontSize: 14.5, color: kInk, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(tr('끄면 손가락은 화면 옮기기·확대만 해요. 펜(스타일러스)을 쓰면 저절로 꺼져요.'), style: TextStyle(fontSize: 12, color: kSub, height: 1.4)),
                  ]),
                ),
                const SizedBox(width: 12),
                _Toggle(_finger),
              ]),
            ),
          ),
          Container(height: 1, color: kLine),
          GestureDetector(
            onTap: () => up(() => _shapeOn = !_shapeOn),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('도형 바로잡기'), style: TextStyle(fontSize: 14.5, color: kInk, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(tr('선·동그라미·네모를 그린 뒤 펜을 잠깐 멈추고 있으면 반듯하게 바뀌어요.'), style: TextStyle(fontSize: 12, color: kSub, height: 1.4)),
                  ]),
                ),
                const SizedBox(width: 12),
                _Toggle(_shapeOn),
              ]),
            ),
          ),
          Container(height: 1, color: kLine),
          GestureDetector(
            onTap: () async {
              Navigator.pop(c);
              await _clearAll();
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Text(tr('이 장 모두 지우기'), style: TextStyle(fontSize: 14.5, color: _strokes.isEmpty ? kMute : kRed, fontWeight: FontWeight.w500)),
            ),
          ),
        ]);
      }),
    );
  }
}

// ───────────────────────── 작은 부품 ─────────────────────────

class _TopBtn extends StatelessWidget {
  final IconData icon;
  final String tip;
  final VoidCallback? onTap;
  const _TopBtn(this.icon, this.tip, this.onTap);
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(width: 42, height: 46, child: Icon(icon, size: 22, color: onTap == null ? const Color(0x401B2437) : _ink)),
        ),
      );
}

class _Toggle extends StatelessWidget {
  final bool on;
  const _Toggle(this.on);
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 44,
        height: 26,
        padding: const EdgeInsets.all(3),
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(color: on ? kBlue : kOff, borderRadius: BorderRadius.circular(13)),
        child: Container(width: 20, height: 20, decoration: const BoxDecoration(color: Color(0xFFFFFFFF), shape: BoxShape.circle)),
      );
}

/// 색 한 칸. color 가 null 이면 「직접 고르기」(무지개)
class _Swatch extends StatelessWidget {
  final Color? color;
  final double d;
  final bool on;
  final VoidCallback onTap;
  const _Swatch(this.color, this.d, this.on, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: d,
          height: d,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? _ink : const Color(0x00000000), width: 1)),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              gradient: color == null ? const SweepGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFFD45C), Color(0xFF6BD68A), Color(0xFF5CC8FF), Color(0xFF8E7CFF), Color(0xFFFF7CC8), Color(0xFFFF6B6B)]) : null,
              border: Border.all(color: const Color(0x1F1B2437), width: 1),
            ),
            child: color == null
                ? Container(
                    width: d * 0.42,
                    height: d * 0.42,
                    decoration: const BoxDecoration(color: Color(0xFFFFFFFF), shape: BoxShape.circle),
                    child: Icon(Icons.add_rounded, size: d * 0.34, color: _ink),
                  )
                : null,
          ),
        ),
      );
}

/// 종이(배경) 고르기 — 작은 노트 그림, 지금 종이 무늬가 비침
class _PaperSlot extends StatelessWidget {
  final String kind;
  final Color color;
  final VoidCallback onTap;
  final double w;
  const _PaperSlot(this.kind, this.color, this.onTap, {this.w = 40});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tr('종이'),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: w,
            height: _dockH,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              Positioned(
                left: (w - 30) / 2,
                width: 30,
                top: 26,
                height: 80,
                child: Container(
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(0xFFF2B34A), width: 1)),
                  clipBehavior: Clip.antiAlias,
                  child: CustomPaint(painter: _PaperPainter(kind == 'plain' ? 'lined' : kind, color, 1, Offset.zero, thumb: true)),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// 올가미 도구 (점선 고리)
class _LassoSlot extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  final double w;
  const _LassoSlot(this.on, this.onTap, {this.w = 40});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tr('올가미'),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: w,
            height: _dockH,
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              padding: EdgeInsets.only(bottom: on ? 22 : 4),
              child: Center(child: AnimatedScale(duration: const Duration(milliseconds: 220), scale: on ? 1.25 : 1, child: CustomPaint(size: const Size(30, 30), painter: _LassoPic(on)))),
            ),
          ),
        ),
      );
}

class _LassoPic extends CustomPainter {
  final bool on;
  _LassoPic(this.on);
  @override
  void paint(Canvas c, Size s) {
    final col = on ? const Color(0xFF2F6FDE) : _ink;
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final loop = Path()..addOval(Rect.fromLTWH(2, 3, s.width - 4, s.height * 0.6));
    _dash(c, loop, p, on: 3.2, off: 2.6);
    final tail = Path()
      ..moveTo(s.width * 0.3, s.height * 0.62)
      ..quadraticBezierTo(s.width * 0.18, s.height * 0.86, s.width * 0.36, s.height * 0.96);
    c.drawPath(tail, p);
  }

  @override
  bool shouldRepaint(_LassoPic o) => o.on != on;
}

/// 펜 꽂이의 펜 한 자루 (고른 펜은 위로 쑥)
class _PenSlot extends StatelessWidget {
  final Pen? pen; // null = 지우개
  final Color color;
  final bool on;
  final VoidCallback onTap;
  final double w;
  const _PenSlot(this.pen, this.color, this.on, this.onTap, {this.w = 40});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: pen == null ? tr('지우개') : _penName(pen!),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: w,
            height: _dockH,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              // 쉴 때는 모두 같은 높이, 고르면 커지면서 위로 쑥
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                left: (w - (on ? 34 : 27)) / 2,
                width: on ? 34 : 27,
                top: on ? 4 : 24,
                height: (on ? 34 : 27) * 72 / 22,
                child: CustomPaint(painter: _PenPic(pen, color)),
              ),
            ]),
          ),
        ),
      );
}

/// 펜 그림 (세로, 끝이 위)
class _PenPic extends CustomPainter {
  final Pen? pen;
  final Color color;
  _PenPic(this.pen, this.color);
  @override
  void paint(Canvas c, Size size) {
    // 그림은 폭 22 기준으로 그리고 칸 크기에 맞춰 늘림
    final k = size.width / 22;
    c.scale(k);
    final s = Size(22, size.height / k);
    final w = s.width, cx = w / 2;
    final edge = Paint()
      ..color = const Color(0x2E1B2437)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final ink = Paint()..color = color.withAlpha(255);
    Paint body(Rect r, [List<Color>? cs]) => Paint()..shader = LinearGradient(colors: cs ?? const [Color(0xFFF7F8FA), Color(0xFFE6E9EE), Color(0xFFD5D9E0)], stops: const [0, 0.55, 1]).createShader(r);
    final lightInk = color.computeLuminance() > 0.85; // 흰색 등은 선을 둘러 보이게

    switch (pen) {
      case null: // 지우개
        final r = RRect.fromRectAndCorners(Rect.fromLTWH(2, 12, w - 4, s.height), topLeft: const Radius.circular(6), topRight: const Radius.circular(6));
        c.drawRRect(r, body(r.outerRect, const [Color(0xFFFFFFFF), Color(0xFFF7F3F4), Color(0xFFEADFE2)]));
        c.drawRRect(r, edge);
        final sl = Rect.fromLTWH(2, 30, w - 4, s.height);
        c.drawRect(sl, body(sl, const [Color(0xFF8FB3EA), Color(0xFF5E8EDB), Color(0xFF4877C8)]));
        c.drawLine(Offset(2, 30), Offset(w - 2, 30), edge);
      case Pen.fountain:
        final b = Rect.fromLTWH(3, 24, w - 6, s.height);
        c.drawRect(b, body(b));
        c.drawRect(b, edge);
        c.drawRect(Rect.fromLTWH(3, 30, w - 6, 3), ink);
        final nib = Path()
          ..moveTo(cx, 1)
          ..quadraticBezierTo(cx + 7.5, 12, cx + 6, 24)
          ..lineTo(cx - 6, 24)
          ..quadraticBezierTo(cx - 7.5, 12, cx, 1)
          ..close();
        c.drawPath(nib, body(Rect.fromLTWH(0, 0, w, 24), const [Color(0xFFE8D9A8), Color(0xFFD4BE78), Color(0xFFB59A4E)]));
        c.drawPath(nib, edge);
        c.drawLine(Offset(cx, 5), Offset(cx, 15), Paint()
          ..color = const Color(0x991B2437)
          ..strokeWidth = 1);
        c.drawCircle(Offset(cx, 15.5), 1.4, Paint()..color = const Color(0x991B2437));
        c.drawCircle(Offset(cx, 2.4), 1.6, ink);
      case Pen.ball:
        final b = Rect.fromLTWH(4, 20, w - 8, s.height);
        c.drawRect(b, body(b));
        c.drawRect(b, edge);
        final cone = Path()
          ..moveTo(cx - 1.5, 5)
          ..lineTo(cx + 1.5, 5)
          ..lineTo(cx + (w - 8) / 2, 20)
          ..lineTo(cx - (w - 8) / 2, 20)
          ..close();
        c.drawPath(cone, body(Rect.fromLTWH(0, 5, w, 15)));
        c.drawPath(cone, edge);
        c.drawCircle(Offset(cx, 4), 1.8, ink);
        c.drawRect(Rect.fromLTWH(4, 26, w - 8, 9), ink);
        if (lightInk) c.drawRect(Rect.fromLTWH(4, 26, w - 8, 9), edge);
      case Pen.pencil:
        final b = Rect.fromLTWH(3, 22, w - 6, s.height);
        c.drawRect(b, body(b, [Color.lerp(color, const Color(0xFFFFFFFF), 0.55)!, Color.lerp(color, const Color(0xFFFFFFFF), 0.25)!, color]));
        c.drawRect(b, edge);
        final wood = Path()
          ..moveTo(cx - 3, 8)
          ..lineTo(cx + 3, 8)
          ..lineTo(w - 3, 22)
          ..lineTo(3, 22)
          ..close();
        c.drawPath(wood, Paint()..color = const Color(0xFFF0D3A8));
        c.drawPath(wood, edge);
        final lead = Path()
          ..moveTo(cx, 1)
          ..lineTo(cx + 3, 8)
          ..lineTo(cx - 3, 8)
          ..close();
        c.drawPath(lead, ink);
        if (lightInk) c.drawPath(lead, edge);
      case Pen.brush:
        final b = Rect.fromLTWH(4, 26, w - 8, s.height);
        c.drawRect(b, body(b, const [Color(0xFF3A4252), Color(0xFF262C38), Color(0xFF181C24)]));
        c.drawRect(Rect.fromLTWH(4, 22, w - 8, 5), body(Rect.fromLTWH(0, 22, w, 5), const [Color(0xFFE7EAF0), Color(0xFFB9C0CC), Color(0xFF8E97A6)]));
        final tip = Path()
          ..moveTo(cx, 0)
          ..cubicTo(cx + 2, 6, cx + 6.5, 13, cx + 5.5, 22)
          ..lineTo(cx - 5.5, 22)
          ..cubicTo(cx - 6.5, 13, cx - 2, 6, cx, 0)
          ..close();
        c.drawPath(tip, ink);
        if (lightInk) c.drawPath(tip, edge);
      case Pen.marker:
        final b = Rect.fromLTWH(2, 24, w - 4, s.height);
        c.drawRect(b, body(b));
        c.drawRect(b, edge);
        c.drawRect(Rect.fromLTWH(2, 24, w - 4, 7), ink);
        final tip = Path()
          ..moveTo(cx - 5, 3)
          ..lineTo(cx + 5, 7)
          ..lineTo(cx + 6, 15)
          ..lineTo(cx - 6, 15)
          ..close();
        c.drawPath(tip, ink);
        c.drawPath(tip, edge);
        final neck = Path()
          ..moveTo(cx - 6, 15)
          ..lineTo(cx + 6, 15)
          ..lineTo(w - 2, 24)
          ..lineTo(2, 24)
          ..close();
        c.drawPath(neck, body(Rect.fromLTWH(0, 15, w, 9)));
        c.drawPath(neck, edge);
    }
  }

  @override
  bool shouldRepaint(_PenPic o) => o.pen != pen || o.color != color;
}

/// 펜 설정 창의 미리 보기 물결
class _Sample extends CustomPainter {
  final Pen pen;
  final Color color;
  final double w;
  _Sample(this.pen, this.color, this.w);
  @override
  void paint(Canvas c, Size s) {
    final st = _Stroke(pen, color, w);
    final cy = s.height / 2;
    for (var x = 18.0; x < s.width - 18; x += 2.5) {
      final t = (x - 18) / (s.width - 36);
      st.add(_Pt(Offset(x, cy + math.sin(t * math.pi * 2.2) * (s.height * 0.2)), 0.35 + 0.6 * math.sin(t * math.pi)));
    }
    c.saveLayer(Offset.zero & s, Paint());
    _paintStroke(c, st);
    c.restore();
  }

  @override
  bool shouldRepaint(_Sample o) => o.pen != pen || o.color != color || o.w != w;
}

// ───────────────────────── 색 직접 고르기 ─────────────────────────

Future<Color?> _pickColor(BuildContext context, Color init) => showDialog<Color>(context: context, builder: (_) => _HsvDialog(init));

class _HsvDialog extends StatefulWidget {
  final Color init;
  const _HsvDialog(this.init);
  @override
  State<_HsvDialog> createState() => _HsvDialogState();
}

class _HsvDialogState extends State<_HsvDialog> {
  late HSVColor _h = HSVColor.fromColor(widget.init);

  String get _hex {
    final v = _h.toColor().toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: _surface,
        surfaceTintColor: _surface,
        title: Text(tr('색 고르기'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
        contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
        content: SizedBox(
          width: 260,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LayoutBuilder(builder: (c, box) {
              final sz = Size(box.maxWidth, 160);
              void at(Offset p) => setState(() => _h = _h.withSaturation((p.dx / sz.width).clamp(0.0, 1.0).toDouble()).withValue(1 - (p.dy / sz.height).clamp(0.0, 1.0).toDouble()));
              return GestureDetector(
                onPanDown: (d) => at(d.localPosition),
                onPanUpdate: (d) => at(d.localPosition),
                child: ClipRRect(borderRadius: BorderRadius.circular(10), child: CustomPaint(size: sz, painter: _SvPainter(_h))),
              );
            }),
            const SizedBox(height: 14),
            LayoutBuilder(builder: (c, box) {
              final wd = box.maxWidth;
              void at(Offset p) => setState(() => _h = _h.withHue(((p.dx / wd).clamp(0.0, 1.0) * 360).toDouble().clamp(0.0, 359.9).toDouble()));
              return GestureDetector(
                onPanDown: (d) => at(d.localPosition),
                onPanUpdate: (d) => at(d.localPosition),
                child: CustomPaint(size: Size(wd, 22), painter: _HuePainter(_h.hue)),
              );
            }),
            const SizedBox(height: 14),
            Row(children: [
              Container(width: 30, height: 30, decoration: BoxDecoration(color: _h.toColor(), shape: BoxShape.circle, border: Border.all(color: const Color(0x261B2437), width: 1))),
              const SizedBox(width: 10),
              Text(_hex, style: const TextStyle(fontSize: 13.5, color: _sub, letterSpacing: 0.4)),
            ]),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('취소'), style: const TextStyle(color: _sub))),
          TextButton(onPressed: () => Navigator.pop(context, _h.toColor()), child: Text(tr('확인'), style: const TextStyle(color: _ink, fontWeight: FontWeight.w700))),
        ],
      );
}

class _SvPainter extends CustomPainter {
  final HSVColor h;
  _SvPainter(this.h);
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()..color = HSVColor.fromAHSV(1, h.hue, 1, 1).toColor());
    c.drawRect(r, Paint()..shader = const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)]).createShader(r));
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xFF000000)]).createShader(r));
    final o = Offset(h.saturation * s.width, (1 - h.value) * s.height);
    c.drawCircle(o, 8, Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    c.drawCircle(o, 9, Paint()
      ..color = const Color(0x40000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_SvPainter o) => o.h != h;
}

class _HuePainter extends CustomPainter {
  final double hue;
  _HuePainter(this.hue);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(0, 5, s.width, s.height - 10);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..shader = LinearGradient(colors: [for (var i = 0; i <= 6; i++) HSVColor.fromAHSV(1, (i * 60.0).clamp(0.0, 360.0).toDouble() % 360, 1, 1).toColor()]).createShader(r));
    final x = hue / 360 * s.width;
    final k = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, s.height / 2), width: 8, height: s.height), const Radius.circular(4));
    c.drawRRect(k, Paint()..color = const Color(0xFFFFFFFF));
    c.drawRRect(k, Paint()
      ..color = const Color(0x401B2437)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_HuePainter o) => o.hue != hue;
}


/// 노트(note.dart) 배경 무늬 — 필기 종이와 같은 그림을 빌려 씀
void paintNotePaper(Canvas c, Size size, String kind, Color color) => _paintPaper(c, size, kind, color, 1.6);
