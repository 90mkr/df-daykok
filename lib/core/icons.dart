// 아임노트 아이콘 — 직접 그린 것 (대표님 11-30: 기존 아이콘은 보기 안 좋고, 색을 넣으면 테마마다 못 쓴다 → 색 없이, 너무 단순하지 않게).
// 가는 선 + 같은 색을 옅게 채운 면. 색은 쓰는 곳에서 한 가지만 준다(테마 색을 그대로 따라감).
// 원본은 24×24 칸의 SVG 길(path) 글자. f = 옅게 채움 · s = 선 · d = 진하게 채운 점.
import 'package:flutter/material.dart';

const _icons = <String, List<(String, String)>>{
  'home': [
    ('f', 'M5.5 10 L12 4.4 L18.5 10 V19 a1 1 0 0 1 -1 1 H6.5 a1 1 0 0 1 -1 -1 Z'),
    ('s', 'M3.4 11.4 L12 4 L20.6 11.4'),
    ('s', 'M5.5 9.8 V19 a1 1 0 0 0 1 1 H17.5 a1 1 0 0 0 1 -1 V9.8'),
    ('s', 'M10 20 V15.2 a2 2 0 0 1 4 0 V20'),
    ('s', 'M16.2 7.5 V5 H18 V9.1'),
  ],
  'memo': [
    ('f', 'M4.6 16.2 L15.2 5.6 a1.9 1.9 0 0 1 2.7 0 l0.5 0.5 a1.9 1.9 0 0 1 0 2.7 L7.8 19.4 L4 20 Z'),
    ('s', 'M4.6 16.2 L15.2 5.6 a1.9 1.9 0 0 1 2.7 0 l0.5 0.5 a1.9 1.9 0 0 1 0 2.7 L7.8 19.4 L4 20 Z'),
    ('s', 'M13.4 7.4 L16.6 10.6'),
    ('s', 'M5.6 15.2 L8.8 18.4'),
    ('s', 'M12 20 H20'),
  ],
  'diary': [
    ('f', 'M3 6.2 C6 4.8 9.5 5 12 6.8 C14.5 5 18 4.8 21 6.2 V18.6 C18 17.4 14.5 17.6 12 19.3 C9.5 17.6 6 17.4 3 18.6 Z'),
    ('s', 'M3 6.2 C6 4.8 9.5 5 12 6.8 C14.5 5 18 4.8 21 6.2 V18.6 C18 17.4 14.5 17.6 12 19.3 C9.5 17.6 6 17.4 3 18.6 Z'),
    ('s', 'M12 6.8 V19.3'),
    ('s', 'M5.6 9.3 C7.1 8.9 8.5 9 9.7 9.6'),
    ('s', 'M5.6 12.3 C7.1 11.9 8.5 12 9.7 12.6'),
    ('s', 'M14.3 9.6 C15.5 9 16.9 8.9 18.4 9.3'),
    ('s', 'M14.3 12.6 C15.5 12 16.9 11.9 18.4 12.3'),
  ],
  'todo': [
    ('f', 'M6.5 4.8 H17.5 a1.5 1.5 0 0 1 1.5 1.5 V19.5 a1.5 1.5 0 0 1 -1.5 1.5 H6.5 a1.5 1.5 0 0 1 -1.5 -1.5 V6.3 a1.5 1.5 0 0 1 1.5 -1.5 Z'),
    ('s', 'M6.5 4.8 H17.5 a1.5 1.5 0 0 1 1.5 1.5 V19.5 a1.5 1.5 0 0 1 -1.5 1.5 H6.5 a1.5 1.5 0 0 1 -1.5 -1.5 V6.3 a1.5 1.5 0 0 1 1.5 -1.5 Z'),
    ('s', 'M10.3 3.2 H13.700000000000001 a1 1 0 0 1 1 1 V5.4 a1 1 0 0 1 -1 1 H10.3 a1 1 0 0 1 -1 -1 V4.2 a1 1 0 0 1 1 -1 Z'),
    ('s', 'M7.8 11.3 l1.3 1.3 l2.1 -2.5'),
    ('s', 'M13.4 11.3 H16.4'),
    ('s', 'M7.8 16.1 l1.3 1.3 l2.1 -2.5'),
    ('s', 'M13.4 16.1 H16.4'),
  ],
  'cal': [
    ('f', 'M4 9.6 V6.5 a1.5 1.5 0 0 1 1.5 -1.5 H18.5 a1.5 1.5 0 0 1 1.5 1.5 V9.6 Z'),
    ('s', 'M5.5 5 H18.5 a1.5 1.5 0 0 1 1.5 1.5 V18.5 a1.5 1.5 0 0 1 -1.5 1.5 H5.5 a1.5 1.5 0 0 1 -1.5 -1.5 V6.5 a1.5 1.5 0 0 1 1.5 -1.5 Z'),
    ('s', 'M4 9.6 H20'),
    ('s', 'M8 3.2 V6.6'),
    ('s', 'M16 3.2 V6.6'),
    ('d', 'M7.1 13.2 a0.9 0.9 0 1 0 1.8 0 a0.9 0.9 0 1 0 -1.8 0 Z'),
    ('d', 'M11.1 13.2 a0.9 0.9 0 1 0 1.8 0 a0.9 0.9 0 1 0 -1.8 0 Z'),
    ('d', 'M15.1 13.2 a0.9 0.9 0 1 0 1.8 0 a0.9 0.9 0 1 0 -1.8 0 Z'),
    ('d', 'M7.1 16.6 a0.9 0.9 0 1 0 1.8 0 a0.9 0.9 0 1 0 -1.8 0 Z'),
    ('d', 'M11.1 16.6 a0.9 0.9 0 1 0 1.8 0 a0.9 0.9 0 1 0 -1.8 0 Z'),
  ],
  'keep': [
    ('f', 'M4.5 4.8 H19.5 a1 1 0 0 1 1 1 V8.0 a1 1 0 0 1 -1 1 H4.5 a1 1 0 0 1 -1 -1 V5.8 a1 1 0 0 1 1 -1 Z'),
    ('s', 'M4.5 4.8 H19.5 a1 1 0 0 1 1 1 V8.0 a1 1 0 0 1 -1 1 H4.5 a1 1 0 0 1 -1 -1 V5.8 a1 1 0 0 1 1 -1 Z'),
    ('s', 'M5 9 V18.5 a1.5 1.5 0 0 0 1.5 1.5 H17.5 a1.5 1.5 0 0 0 1.5 -1.5 V9'),
    ('s', 'M9.8 12.6 H14.2'),
  ],
  'link': [
    ('s', 'M12.00 3.40 L14.35 9.36 L20.75 9.76 L15.80 13.84 L17.41 20.04 L12.00 16.60 L6.59 20.04 L8.20 13.84 L3.25 9.76 L9.65 9.36 Z'),
  ],
  'add': [
    ('s', 'M12 4.5 V19.5'),
    ('s', 'M4.5 12 H19.5'),
  ],
  'shop': [
    ('f', 'M5.7 7.4 H20.2 L18.6 13.4 H6.9 Z'),
    ('s', 'M2.8 4.6 H5.1 L7.3 15.6 H18.4'),
    ('s', 'M5.7 7.4 H20.2 L18.6 13.4 H6.9'),
    ('s', 'M10.5 7.4 V13.4'),
    ('s', 'M15.2 7.4 V13.4'),
    ('s', 'M7.4 18.8 a1.4 1.4 0 1 0 2.8 0 a1.4 1.4 0 1 0 -2.8 0 Z'),
    ('s', 'M15.6 18.8 a1.4 1.4 0 1 0 2.8 0 a1.4 1.4 0 1 0 -2.8 0 Z'),
  ],
  'money': [
    ('f', 'M5 7.4 a7 3 0 1 0 14 0 a7 3 0 1 0 -14 0 Z'),
    ('s', 'M5 7.4 a7 3 0 1 0 14 0 a7 3 0 1 0 -14 0 Z'),
    ('s', 'M5 7.4 V12 c0 1.66 3.13 3 7 3 s7 -1.34 7 -3 V7.4'),
    ('s', 'M5 12 V16.6 c0 1.66 3.13 3 7 3 s7 -1.34 7 -3 V12'),
  ],
  'card': [
    ('f', 'M4.5 6 H19.5 a1.5 1.5 0 0 1 1.5 1.5 V17.5 a1.5 1.5 0 0 1 -1.5 1.5 H4.5 a1.5 1.5 0 0 1 -1.5 -1.5 V7.5 a1.5 1.5 0 0 1 1.5 -1.5 Z'),
    ('s', 'M4.5 6 H19.5 a1.5 1.5 0 0 1 1.5 1.5 V17.5 a1.5 1.5 0 0 1 -1.5 1.5 H4.5 a1.5 1.5 0 0 1 -1.5 -1.5 V7.5 a1.5 1.5 0 0 1 1.5 -1.5 Z'),
    ('s', 'M7.0 11.2 a1.6 1.6 0 1 0 3.2 0 a1.6 1.6 0 1 0 -3.2 0 Z'),
    ('s', 'M5.8 16.2 c0.4 -1.7 1.5 -2.4 2.8 -2.4 s2.4 0.7 2.8 2.4'),
    ('s', 'M14.2 10.6 H18'),
    ('s', 'M14.2 13.6 H17'),
    ('s', 'M10.4 6 V4.2 H13.6 V6'),
  ],
  'care': [
    // 체중계 — 둥근 판 + 바늘 창
    ('s', 'M6.5 3.8 H17.5 a2.7 2.7 0 0 1 2.7 2.7 V17.5 a2.7 2.7 0 0 1 -2.7 2.7 H6.5 a2.7 2.7 0 0 1 -2.7 -2.7 V6.5 a2.7 2.7 0 0 1 2.7 -2.7 Z'),
    ('s', 'M8.6 7.2 a3.4 3.4 0 0 1 6.8 0 Z'),
    ('s', 'M12 7.2 L13.3 4.9'),
    ('s', 'M8.3 16.6 H9.9'),
    ('s', 'M14.1 16.6 H15.7'),
  ],
  'dday': [
    ('f', 'M5 11.6 H19 V19 a1 1 0 0 1 -1 1 H6 a1 1 0 0 1 -1 -1 Z'),
    ('s', 'M5 11.6 V19 a1 1 0 0 0 1 1 H18 a1 1 0 0 0 1 -1 V11.6'),
    ('s', 'M4.8 8 H19.2 a0.8 0.8 0 0 1 0.8 0.8 V10.799999999999999 a0.8 0.8 0 0 1 -0.8 0.8 H4.8 a0.8 0.8 0 0 1 -0.8 -0.8 V8.8 a0.8 0.8 0 0 1 0.8 -0.8 Z'),
    ('s', 'M12 8 V20'),
    ('s', 'M12 8 C10.6 4.4 6.9 4.3 7.5 6.5 C7.9 8 10.5 8 12 8'),
    ('s', 'M12 8 C13.4 4.4 17.1 4.3 16.5 6.5 C16.1 8 13.5 8 12 8'),
  ],
  'alarm': [
    ('f', 'M6.5 16.4 V11 a5.5 5.5 0 0 1 11 0 V16.4 L19 18.4 H5 Z'),
    ('s', 'M6.5 16.4 V11 a5.5 5.5 0 0 1 11 0 V16.4 L19 18.4 H5 Z'),
    ('s', 'M12 5.5 V4'),
    ('s', 'M10.2 20.4 a1.9 1.9 0 0 0 3.6 0'),
    ('s', 'M3.6 9 a8.6 8.6 0 0 1 2 -3.4'),
    ('s', 'M20.4 9 a8.6 8.6 0 0 0 -2 -3.4'),
  ],
  'soon': [
    ('f', 'M9.3 20.5 c0.2 -1.7 1.5 -2.5 2.7 -3.3 c1.2 0.8 2.5 1.6 2.7 3.3 Z'),
    ('f', 'M9.5 7.6 H14.5 c-0.5 1.1 -1.6 1.8 -2.5 2.4 c-0.9 -0.6 -2 -1.3 -2.5 -2.4 Z'),
    ('s', 'M7 3.5 H17'),
    ('s', 'M7 20.5 H17'),
    ('s', 'M8.2 3.5 V6.5 c0 2.3 3.8 3.3 3.8 5.5 c0 -2.2 3.8 -3.2 3.8 -5.5 V3.5'),
    ('s', 'M8.2 20.5 V17.5 c0 -2.3 3.8 -3.3 3.8 -5.5 c0 2.2 3.8 3.2 3.8 5.5 V20.5'),
  ],
  // 마이크 (말로 적기)
  'mic': [
    ('f', 'M12 3 a3 3 0 0 1 3 3 V11 a3 3 0 0 1 -6 0 V6 a3 3 0 0 1 3 -3 Z'),
    ('s', 'M12 3 a3 3 0 0 1 3 3 V11 a3 3 0 0 1 -6 0 V6 a3 3 0 0 1 3 -3 Z'),
    ('s', 'M5.8 11.2 a6.2 6.2 0 0 0 12.4 0'),
    ('s', 'M12 17.4 V20.6'),
    ('s', 'M8.8 20.6 H15.2'),
  ],
  // 여러 달 달력: 뒤에 한 장이 겹쳐 보이는 달력 + 머리 띠 + 날짜 점 (대표님 11-30: 디자인 보완)
  'months': [
    ('s', 'M8.2 4.4 V4.2 a1.5 1.5 0 0 1 1.5 -1.5 H19.3 a1.5 1.5 0 0 1 1.5 1.5 V14.6 a1.5 1.5 0 0 1 -1.5 1.5 H19'),
    ('f', 'M3.2 11 V8.1 a1.5 1.5 0 0 1 1.5 -1.5 H15.3 a1.5 1.5 0 0 1 1.5 1.5 V11 Z'),
    ('s', 'M4.7 6.6 H15.3 a1.5 1.5 0 0 1 1.5 1.5 V19.8 a1.5 1.5 0 0 1 -1.5 1.5 H4.7 a1.5 1.5 0 0 1 -1.5 -1.5 V8.1 a1.5 1.5 0 0 1 1.5 -1.5 Z'),
    ('s', 'M3.2 11 H16.8'),
    ('s', 'M6.9 5 V8.1'),
    ('s', 'M13.1 5 V8.1'),
    ('d', 'M5.95 14.2 a0.85 0.85 0 1 0 1.7 0 a0.85 0.85 0 1 0 -1.7 0 Z'),
    ('d', 'M9.15 14.2 a0.85 0.85 0 1 0 1.7 0 a0.85 0.85 0 1 0 -1.7 0 Z'),
    ('d', 'M12.35 14.2 a0.85 0.85 0 1 0 1.7 0 a0.85 0.85 0 1 0 -1.7 0 Z'),
    ('d', 'M5.95 17.6 a0.85 0.85 0 1 0 1.7 0 a0.85 0.85 0 1 0 -1.7 0 Z'),
    ('d', 'M9.15 17.6 a0.85 0.85 0 1 0 1.7 0 a0.85 0.85 0 1 0 -1.7 0 Z'),
  ],
};

bool hasDkIcon(String id) => _icons.containsKey(id);

/// 직접 그린 아이콘. 없는 이름이면 [fallback] 글꼴 아이콘을 쓴다.
class DkIcon extends StatelessWidget {
  final String id;
  final double size;
  final Color color;
  final IconData? fallback;
  const DkIcon(this.id, {super.key, this.size = 24, required this.color, this.fallback});
  @override
  Widget build(BuildContext context) {
    if (!_icons.containsKey(id)) return Icon(fallback ?? Icons.circle_outlined, size: size, color: color);
    return CustomPaint(size: Size.square(size), painter: _IconPaint(id, color));
  }
}

final _cache = <String, List<(String, Path)>>{};

class _IconPaint extends CustomPainter {
  final String id;
  final Color color;
  const _IconPaint(this.id, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final layers = _cache[id] ??= [for (final l in _icons[id]!) (l.$1, svgPath(l.$2))];
    final k = size.width / 24;
    canvas.save();
    canvas.scale(k);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      // 크게 그려도 선은 굵어지지 않게 (화면에서 1.3 을 넘지 않음 — 대표님: 가는 선)
      ..strokeWidth = k > 1 ? 1.3 / k : 1.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final solid = Paint()..color = color;
    for (final l in layers) {
      // 옅게 채운 면은 그리지 않는다 — 회색으로 보여 칙칙하다 하심(대표님 11-30). 선만, 안은 투명
      if (l.$1 == 'f') continue;
      canvas.drawPath(l.$2, l.$1 == 'd' ? solid : line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPaint old) => old.id != id || old.color != color;
}

/// SVG 길 글자를 그림 길로 (M L H V C S Q A Z 와 그 작은 글자)
Path svgPath(String d) {
  final p = Path();
  final tok = RegExp(r'[MmLlHhVvCcSsQqAaZz]|-?\d*\.?\d+(?:e-?\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  double x = 0, y = 0, sx = 0, sy = 0, cx = 0, cy = 0; // 지금 자리 · 시작 자리 · 앞 곡선의 조절점
  var cmd = '';
  var prev = '';
  double n() => double.parse(tok[i++]);
  bool isCmd(String t) => t.length == 1 && RegExp(r'[A-Za-z]').hasMatch(t);
  while (i < tok.length) {
    if (isCmd(tok[i])) cmd = tok[i++];
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + n();
        y = oy + n();
        p.moveTo(x, y);
        sx = x;
        sy = y;
        cmd = rel ? 'l' : 'L';
        break;
      case 'L':
        x = ox + n();
        y = oy + n();
        p.lineTo(x, y);
        break;
      case 'H':
        x = ox + n();
        p.lineTo(x, y);
        break;
      case 'V':
        y = oy + n();
        p.lineTo(x, y);
        break;
      case 'C':
        final x1 = ox + n(), y1 = oy + n();
        cx = ox + n();
        cy = oy + n();
        x = ox + n();
        y = oy + n();
        p.cubicTo(x1, y1, cx, cy, x, y);
        break;
      case 'S':
        final smooth = prev == 'C' || prev == 'S';
        final x1 = smooth ? 2 * x - cx : x, y1 = smooth ? 2 * y - cy : y;
        cx = ox + n();
        cy = oy + n();
        x = ox + n();
        y = oy + n();
        p.cubicTo(x1, y1, cx, cy, x, y);
        break;
      case 'Q':
        cx = ox + n();
        cy = oy + n();
        x = ox + n();
        y = oy + n();
        p.quadraticBezierTo(cx, cy, x, y);
        break;
      case 'A':
        final rx = n(), ry = n(), rot = n();
        final large = n() != 0, sweep = n() != 0;
        x = ox + n();
        y = oy + n();
        p.arcToPoint(Offset(x, y), radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: large, clockwise: sweep);
        break;
      case 'Z':
        p.close();
        x = sx;
        y = sy;
        break;
      default:
        i++;
    }
    prev = cmd.toUpperCase();
  }
  return p;
}
