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
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/ui.dart';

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

// 종이
const _papers = ['plain', 'lined', 'grid', 'dot'];
String _paperName(String k) => switch (k) { 'lined' => tr('줄'), 'grid' => tr('모눈'), 'dot' => tr('점'), _ => tr('무지') };
const _paperColors = <int>[0xFFFFFFFF, 0xFFFBF7EC, 0xFFF4F5F7, 0xFFF0F5FC];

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
  const gap = 30.0;
  final line = Paint()
    ..color = const Color(0x262F4A78)
    ..strokeWidth = 1 / scale;
  switch (kind) {
    case 'lined':
      for (var y = gap * 1.2; y < size.height; y += gap) {
        c.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
    case 'grid':
      final g = Paint()
        ..color = const Color(0x1C2F4A78)
        ..strokeWidth = 1 / scale;
      for (var y = gap / 2; y < size.height; y += gap / 1.5) {
        c.drawLine(Offset(0, y), Offset(size.width, y), g);
      }
      for (var x = gap / 2; x < size.width; x += gap / 1.5) {
        c.drawLine(Offset(x, 0), Offset(x, size.height), g);
      }
    case 'dot':
      final d = Paint()..color = const Color(0x3D2F4A78);
      for (var y = gap / 2; y < size.height; y += gap / 1.5) {
        for (var x = gap / 2; x < size.width; x += gap / 1.5) {
          c.drawCircle(Offset(x, y), 1.05, d);
        }
      }
  }
}

class _PaperPainter extends CustomPainter {
  final String kind;
  final Color color;
  final double scale;
  final Offset pan;
  _PaperPainter(this.kind, this.color, this.scale, this.pan);
  @override
  void paint(Canvas c, Size size) {
    c.drawRect(Offset.zero & size, Paint()..color = color);
    c.save();
    c.translate(pan.dx, pan.dy);
    c.scale(scale);
    _paintPaper(c, size, kind, color, scale);
    c.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter o) => o.kind != kind || o.color != color || o.scale != scale || o.pan != pan;
}

class _InkPainter extends CustomPainter {
  final ui.Picture pic;
  final _Stroke? live;
  final double scale;
  final Offset pan;
  final Offset? ring; // 지우개 자리 (종이 좌표)
  final double ringR;
  final int tick;
  _InkPainter(this.pic, this.live, this.scale, this.pan, this.ring, this.ringR, this.tick);
  @override
  void paint(Canvas c, Size size) {
    c.saveLayer(Offset.zero & size, Paint());
    c.translate(pan.dx, pan.dy);
    c.scale(scale);
    c.drawPicture(pic);
    if (live != null) _paintStroke(c, live!);
    c.restore();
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
  final _undo = <List<_Stroke>>[];
  final _redo = <List<_Stroke>>[];

  // 도구
  Pen _pen = Pen.fountain;
  bool _erasing = false;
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
  Offset? _lastCanvas;
  Offset? _ring;
  List<_Stroke>? _wipeSnap;
  bool _wiped = false;
  final _swallow = <int>{}; // 무시하는 손가락(손바닥)

  // 확대·이동
  double _scale = 1;
  Offset _pan = Offset.zero;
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
    if (d == 'paper') WidgetsBinding.instance.addPostFrameCallback((_) => _openPaper());
  }

  @override
  void dispose() {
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
            'penSeen': _penSeen,
            'recent': _recent,
          }));
    } catch (_) {}
  }

  // ── 다시 고칠 자료 ──
  Uint8List _toData() {
    String n(double v) => v.toStringAsFixed(1);
    return Uint8List.fromList(utf8.encode(jsonEncode({
      'v': 1,
      'paper': _paper,
      'pc': _paperC.toARGB32(),
      's': [
        for (final s in _strokes)
          {
            'k': s.pen?.index ?? -1,
            'c': s.c.toARGB32(),
            'w': s.w,
            'p': [for (final t in s.pts) ...[n(t.o.dx), n(t.o.dy), t.p.toStringAsFixed(2)]].join(','),
          }
      ],
    })));
  }

  void _fromData(Map<String, dynamic> j) {
    try {
      if (_papers.contains(j['paper'])) _paper = j['paper'] as String;
      if (j['pc'] is int) _paperC = Color(j['pc'] as int);
      _keepPaper = true;
      for (final m in (j['s'] as List? ?? const [])) {
        final k = (m['k'] as num).toInt();
        final s = _Stroke(k < 0 || k >= Pen.values.length ? null : Pen.values[k], Color(m['c'] as int), (m['w'] as num).toDouble());
        final v = (m['p'] as String).split(',').map(double.parse).toList();
        for (var i = 0; i + 2 < v.length; i += 3) {
          s.add(_Pt(Offset(v[i], v[i + 1]), v[i + 2]));
        }
        if (s.pts.isNotEmpty) _strokes.add(s);
      }
      _ver++;
    } catch (_) {}
  }

  // ── 되돌리기 ──
  void _push(List<_Stroke> snap) {
    _undo.add(snap);
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  void _doUndo() {
    if (_undo.isEmpty) return;
    _redo.add(List.of(_strokes));
    _strokes
      ..clear()
      ..addAll(_undo.removeLast());
    setState(() => _ver++);
  }

  void _doRedo() {
    if (_redo.isEmpty) return;
    _undo.add(List.of(_strokes));
    _strokes
      ..clear()
      ..addAll(_redo.removeLast());
    setState(() => _ver++);
  }

  Future<void> _clearAll() async {
    if (_strokes.isEmpty) return;
    if (!await confirm(context, tr('이 장을 모두 지울까요?'), yes: tr('모두 지우기'))) return;
    _push(List.of(_strokes));
    _strokes.clear();
    setState(() => _ver++);
  }

  // ── 좌표 ──
  Offset _toCanvas(Offset p) => (p - _pan) / _scale;

  void _clampPan() {
    final w = _size.width, h = _size.height;
    _pan = Offset(_pan.dx.clamp(w - w * _scale, 0.0).toDouble(), _pan.dy.clamp(h - h * _scale, 0.0).toDouble());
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
      final s = (_gScale0 * d / _gDist0).clamp(1.0, 5.0).toDouble();
      final anchor = (_gFocal0 - _gPan0) / _gScale0; // 처음 잡은 자리(종이 좌표)가 손가락 가운데를 따라옴
      _scale = s;
      _pan = f - anchor * s;
    } else {
      if (_scale <= 1.001) return; // 확대하지 않았으면 한 손가락으로는 아무것도 안 함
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
    if (_panel != null) {
      setState(() => _panel = null);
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
    final q = _toCanvas(e.localPosition);
    _lastCanvas = q;
    if (erase) _ring = q;
    if (erase && _eraseWhole) {
      _mode = 'wipe';
      _wipeSnap = List.of(_strokes);
      _wiped = false;
      _wipeAt(q, q);
      setState(() {});
      return;
    }
    _mode = 'ink';
    final s = erase ? _Stroke(null, const Color(0xFF000000), _eraseW) : _Stroke(_pen, _col[_pen]!, _wid[_pen]!);
    s.add(_Pt(q, _isPen(e) ? _press(e, 0.5, e.localPosition) : 0.7));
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
    if (_ring != null) _ring = q;
    if (_mode == 'wipe') {
      _wipeAt(_lastCanvas ?? q, q);
      _lastCanvas = q;
      setState(() => _tick++);
      return;
    }
    final s = _live;
    if (s == null) return;
    if ((q - s.pts.last.o).distance < 0.6 / _scale) return;
    final p = _press(e, s.pts.last.p, _lastScreen);
    _lastScreen = e.localPosition;
    _lastCanvas = q;
    s.add(_Pt(q, p));
    setState(() => _tick++);
  }

  void _up(PointerEvent e) {
    if (_swallow.remove(e.pointer)) return;
    if (_touch.containsKey(e.pointer)) {
      _touchUp(e.pointer);
      return;
    }
    if (e.pointer != _ptr) return;
    if (_mode == 'wipe') {
      if (_wiped) _push(_wipeSnap!);
    } else if (_live != null) {
      _push(List.of(_strokes));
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
    if (_mode == 'wipe' && _wiped) {
      _strokes
        ..clear()
        ..addAll(_wipeSnap!);
      _ver++;
    }
    final id = _ptr;
    final wasTouch = _ptrTouch;
    final at = _lastScreen;
    _endPtr();
    if (id != null && wasTouch) _touchDown(id, at);
  }

  void _endPtr() {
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
    for (final s in _strokes) {
      _paintStroke(c, s);
    }
    old?.dispose();
    _pic = rec.endRecording();
    _picVer = _ver;
    return _pic!;
  }

  // ── 저장 · 닫기 ──
  Future<void> _done() async {
    if (_busy) return;
    if (_strokes.isEmpty || _size.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _busy = true);
    DrawOut? out;
    try {
      final k = MediaQuery.devicePixelRatioOf(context).clamp(2.0, 3.0).toDouble();
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.scale(k);
      _paintPaper(c, _size, _paper, _paperC, 1);
      c.saveLayer(Offset.zero & _size, Paint());
      for (final s in _strokes) {
        _paintStroke(c, s);
      }
      c.restore();
      final img = await rec.endRecording().toImage((_size.width * k).round(), (_size.height * k).round());
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      if (bd != null) out = DrawOut(bd.buffer.asUint8List(), _toData());
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, out);
  }

  Future<void> _close() async {
    if (_strokes.isEmpty || _undo.isEmpty) {
      Navigator.pop(context);
      return;
    }
    if (await confirm(context, tr('저장하지 않고 닫을까요?'), yes: tr('닫기')) && mounted) Navigator.pop(context);
  }

  // ── 도구 고르기 ──
  void _tapPen(Pen p) {
    setState(() {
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
    final w = _size.width;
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
        if (_panel != null) {
          setState(() => _panel = null);
          return;
        }
        _close();
      },
      child: Scaffold(
        backgroundColor: _paperC,
        body: Column(children: [
          // 위 막대
          Container(
            padding: EdgeInsets.only(top: pad.top),
            decoration: BoxDecoration(color: _paperC, border: const Border(bottom: BorderSide(color: _rule, width: 1))),
            child: SizedBox(
              height: 52,
              child: Row(children: [
                const SizedBox(width: 4),
                _TopBtn(Icons.close_rounded, tr('닫기'), _close),
                const Spacer(),
                _TopBtn(Icons.undo_rounded, tr('되돌리기'), _undo.isEmpty ? null : _doUndo),
                _TopBtn(Icons.redo_rounded, tr('다시하기'), _redo.isEmpty ? null : _doRedo),
                const Spacer(),
                _TopBtn(Icons.tune_rounded, tr('종이'), _openPaper),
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
              if (sz != _size) {
                _size = sz;
                _clampPan();
              }
              if (widget.demo != null && !_demoDone) WidgetsBinding.instance.addPostFrameCallback((_) => _demo());
              return Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _PaperPainter(_paper, _paperC, _scale, _pan))),
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _up,
                    onPointerCancel: _cancel,
                    child: RepaintBoundary(child: CustomPaint(painter: _InkPainter(_committed(), _live, _scale, _pan, _ring, _eraseW / 2, _tick), size: Size.infinite)),
                  ),
                ),
                if (_strokes.isEmpty && _live == null)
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
                if (_scale > 1.01)
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _scale = 1;
                          _pan = Offset.zero;
                        }),
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(color: const Color(0xE61B2437), borderRadius: BorderRadius.circular(14)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('${(_scale * 100).round()}%', textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFFFFFF))),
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
                    bottom: 14 + pad.bottom + 66 + 10,
                    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: _panel == 'erase' ? _erasePanel() : _penPanel())),
                  ),
                // 펜 꽂이
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 14 + pad.bottom,
                  child: Center(child: _dock()),
                ),
              ]);
            }),
          ),
        ]),
      ),
    );
  }

  Widget _dock() => Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _rule, width: 1),
          boxShadow: const [BoxShadow(color: Color(0x161B2437), blurRadius: 18)],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final p in Pen.values) _PenSlot(p, _col[p]!, !_erasing && _pen == p, () => _tapPen(p)),
          _PenSlot(null, const Color(0xFFF2A7B5), _erasing, _tapEraser),
          Container(width: 1, height: 30, margin: const EdgeInsets.fromLTRB(6, 0, 8, 0), color: _rule),
          GestureDetector(
            onTap: () => setState(() {
              _erasing = false;
              _panel = _panel == 'pen' ? null : 'pen';
            }),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 36,
              height: 66,
              child: Center(
                child: Container(
                  width: 28,
                  height: 28,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x401B2437), width: 1)),
                  child: Container(decoration: BoxDecoration(color: _col[_pen], shape: BoxShape.circle, border: Border.all(color: const Color(0x1A1B2437), width: 1))),
                ),
              ),
            ),
          ),
        ]),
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
      const SizedBox(height: 6),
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
          Row(children: [
            for (final k in _papers)
              Expanded(
                child: GestureDetector(
                  onTap: () => up(() => _paper = k),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(children: [
                      AspectRatio(
                        aspectRatio: 0.78,
                        child: Container(
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: _paper == k ? _ink : const Color(0x331B2437), width: 1), boxShadow: kShadow),
                          clipBehavior: Clip.antiAlias,
                          child: CustomPaint(painter: _PaperPainter(k, _paperC, 1, Offset.zero)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_paperName(k), style: TextStyle(fontSize: 12.5, color: _paper == k ? kInk : kSub, fontWeight: _paper == k ? FontWeight.w700 : FontWeight.w400)),
                    ]),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 18),
          Text(tr('종이 색'), style: TextStyle(fontSize: 13, color: kSub, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(children: [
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

/// 펜 꽂이의 펜 한 자루 (고른 펜은 위로 쑥)
class _PenSlot extends StatelessWidget {
  final Pen? pen; // null = 지우개
  final Color color;
  final bool on;
  final VoidCallback onTap;
  const _PenSlot(this.pen, this.color, this.on, this.onTap);
  @override
  Widget build(BuildContext context) => Tooltip(
        message: pen == null ? tr('지우개') : _penName(pen!),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 38,
            height: 66,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 170),
                curve: Curves.easeOutCubic,
                left: 8,
                width: 22,
                top: on ? 5 : 17,
                height: 72,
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
  void paint(Canvas c, Size s) {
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
