// 필기 — 손가락·펜으로 쓴 그대로 그림 한 장으로 만든다
import '../core/l10n.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class _Stroke {
  final Color color;
  final double w;
  final List<Offset> pts;
  _Stroke(this.color, this.w, this.pts);
}

void _paintStrokes(Canvas c, List<_Stroke> strokes) {
  for (final s in strokes) {
    final p = Paint()
      ..color = s.color
      ..strokeWidth = s.w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    if (s.pts.length == 1) {
      c.drawCircle(s.pts.first, s.w / 2, Paint()..color = s.color);
      continue;
    }
    final path = Path()..moveTo(s.pts.first.dx, s.pts.first.dy);
    for (var i = 1; i < s.pts.length - 1; i++) {
      final mid = Offset((s.pts[i].dx + s.pts[i + 1].dx) / 2, (s.pts[i].dy + s.pts[i + 1].dy) / 2);
      path.quadraticBezierTo(s.pts[i].dx, s.pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(s.pts.last.dx, s.pts.last.dy);
    c.drawPath(path, p);
  }
}

class _Board extends CustomPainter {
  final List<_Stroke> strokes;
  final int tick;
  _Board(this.strokes, this.tick);
  @override
  void paint(Canvas canvas, Size size) => _paintStrokes(canvas, strokes);
  @override
  bool shouldRepaint(_Board o) => o.tick != tick;
}

/// 필기 화면을 열고, 「완료」하면 그림(PNG)을 돌려준다
Future<Uint8List?> openDraw(BuildContext context) => Navigator.of(context).push<Uint8List>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const DrawPage()));

class DrawPage extends StatefulWidget {
  const DrawPage({super.key});
  @override
  State<DrawPage> createState() => _DrawPageState();
}

class _DrawPageState extends State<DrawPage> {
  final _strokes = <_Stroke>[];
  int _tick = 0;
  Color _color = kInk;
  double _w = 3.2;
  bool _erase = false;
  Size _size = Size.zero;
  bool _busy = false;

  void _down(Offset p) {
    _strokes.add(_Stroke(_erase ? Colors.white : _color, _erase ? 24 : _w, [p]));
    setState(() => _tick++);
  }

  void _move(Offset p) {
    if (_strokes.isEmpty) return;
    _strokes.last.pts.add(p);
    setState(() => _tick++);
  }

  Future<void> _done() async {
    if (_busy) return;
    if (_strokes.isEmpty || _size.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _busy = true);
    Uint8List? out;
    try {
      const k = 2.0;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.scale(k);
      c.drawRect(Offset.zero & _size, Paint()..color = Colors.white);
      _paintStrokes(c, _strokes);
      final img = await rec.endRecording().toImage((_size.width * k).round(), (_size.height * k).round());
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      out = bd?.buffer.asUint8List();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, out);
  }

  Widget _dot(Color c) => GestureDetector(
        onTap: () => setState(() {
          _color = c;
          _erase = false;
        }),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
          child: Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: (!_erase && _color == c) ? kInk : Colors.transparent, width: 1)),
            child: Container(width: 18, height: 18, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          ),
        ),
      );

  Widget _thick(double w) => GestureDetector(
        onTap: () => setState(() {
          _w = w;
          _erase = false;
        }),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 34,
          height: 42,
          child: Center(child: Container(width: 18, height: w + 0.5, decoration: BoxDecoration(color: (!_erase && _w == w) ? kInk : kMute, borderRadius: BorderRadius.circular(4)))),
        ),
      );

  Widget _tool(IconData i, String label, VoidCallback onTap, {bool on = false}) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 20, color: on ? kBlue : kInk),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10.5, color: on ? kBlue : kSub)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kCover,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 12, 2),
                  child: Row(children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('취소'), style: TextStyle(fontSize: 14.5, color: kSub))),
                    Expanded(child: Center(child: Text(tr('필기'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)))),
                    GestureDetector(
                      onTap: _done,
                      child: Container(
                        height: 36,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(10)),
                        child: Text(_busy ? tr('저장 중') : tr('완료'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                      ),
                    ),
                  ]),
                ),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine, width: 1), boxShadow: kShadow),
                    child: LayoutBuilder(builder: (ctx, box) {
                      _size = Size(box.maxWidth, box.maxHeight);
                      return Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) => _down(e.localPosition),
                        onPointerMove: (e) => _move(e.localPosition),
                        child: Stack(fit: StackFit.expand, children: [
                          if (_strokes.isEmpty) Center(child: Text(tr('여기에 손가락이나 펜으로 써 보세요'), style: TextStyle(fontSize: 13.5, color: kMute, fontWeight: FontWeight.w300))),
                          RepaintBoundary(child: CustomPaint(painter: _Board(_strokes, _tick), size: Size.infinite)),
                        ]),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  child: Row(children: [
                    _dot(kInk),
                    _dot(kBlue),
                    _dot(kRed),
                    const SizedBox(width: 4),
                    _thick(2),
                    _thick(3.2),
                    _thick(6),
                    const Spacer(),
                    _tool(Icons.auto_fix_normal_outlined, tr('지우개'), () => setState(() => _erase = !_erase), on: _erase),
                    _tool(Icons.undo_rounded, tr('되돌리기'), () {
                      if (_strokes.isEmpty) return;
                      _strokes.removeLast();
                      setState(() => _tick++);
                    }),
                    _tool(Icons.delete_outline_rounded, tr('모두'), () {
                      _strokes.clear();
                      setState(() => _tick++);
                    }),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}
