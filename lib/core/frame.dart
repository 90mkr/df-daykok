// 데이콕 틀 — 흰 종이 한 장 + 오른쪽 색인 탭
// 대표님 11-29: 실사 다이어리가 아니라 깔끔한 디지털 화면. 옆에 색인 탭만 붙여 다이어리 느낌을 준다.
//   휴대폰에서는 종이가 왼쪽 화면 밖까지 이어진 것처럼 (글 쓰는 자리가 넓게).
//   고른 탭은 짙은 바탕 + 밝은 글.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'feature.dart';
import 'l10n.dart';
import 'theme.dart';

class DayFrame extends StatefulWidget {
  final Widget child;
  final List<Feat> tabs;
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onMore;
  const DayFrame({super.key, required this.child, required this.tabs, required this.tab, required this.onTab, required this.onMore});
  @override
  State<DayFrame> createState() => _DayFrameState();
}

// 탭 숨김 (대표님 11-29): 탭은 손이 갈 때만 다 보이고, 잠깐 지나거나 종이를 만지면 종이가 넓어지며 탭은 반쯤만 남는다.
//   숨은 탭을 눌러도 한 번에 그 탭으로 가고, 그때 탭이 다시 다 나온다.
class _DayFrameState extends State<DayFrame> {
  bool _open = true;
  Timer? _t;
  late final bool _keep = Uri.base.queryParameters['open'] == '1'; // 화면 확인용: 늘 펼침

  @override
  void initState() {
    super.initState();
    _later();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _later() {
    _t?.cancel();
    if (_keep) return;
    _t = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _open = false);
    });
  }

  void _show() {
    if (!_open) setState(() => _open = true);
    _later();
  }

  void _hide() {
    if (_keep || !_open) return;
    _t?.cancel();
    setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    final tab = widget.tab;
    final sk = gSkin;
    final leather = sk.deco == 'leather';
    return CustomPaint(
      painter: leather ? _Leather(sk.cover) : _Flat(sk.cover),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: LayoutBuilder(builder: (ctx, box) {
              final h = box.maxHeight;
              final bleed = MediaQuery.of(ctx).size.width < 600;
              // 홈 탭은 아이콘만(낮게) — 나머지 탭이 자리를 더 쓰게 (대표님 11-29)
              const homeH = 44.0;
              final hasHome = tabs.isNotEmpty && tabs.first.id == 'home';
              final rest = tabs.length - (hasHome ? 1 : 0);
              final gap = sk.tabGap; // 탭 사이 (기본 테마 2픽셀 — 대표님 11-29)
              final tabH = rest <= 0 ? 60.0 : ((h - 96 - 80 - (hasHome ? homeH + gap : 0)) / rest - gap).clamp(38.0, 76.0);
              const dur = Duration(milliseconds: 260);
              final paperTop = bleed ? (leather ? 10.0 : 6.0) : 12.0;
              final paperBottom = bleed ? (leather ? 16.0 : 6.0) : 12.0;
              Color fg(int i) => tab == i ? sk.tabOnFg : sk.tabFg;
              return Stack(clipBehavior: Clip.none, children: [
                // 가죽 테마: 종이를 감싼 겉장 (종이보다 조금 크고 바느질 선이 돈다)
                if (leather)
                  AnimatedPositioned(
                    duration: dur,
                    curve: Curves.easeOut,
                    left: bleed ? -30 : 2,
                    top: paperTop - 8,
                    right: (_open ? 50 : 30) - 12,
                    bottom: paperBottom - 12,
                    child: CustomPaint(painter: _Board(sk.paperR + 8)),
                  ),
                // 색인 탭 (종이 뒤에서 오른쪽으로 나옴)
                Positioned(
                  right: 6,
                  top: 96,
                  child: Column(children: [
                    for (var i = 0; i < tabs.length; i++)
                      GestureDetector(
                        onTap: () {
                          // 숨어 있어도 한 번에: 탭이 다시 나오면서 그 탭으로 넘어간다 (대표님 11-29)
                          _show();
                          widget.onTab(i);
                        },
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 54,
                          height: tabs[i].id == 'home' ? homeH : tabH,
                          margin: EdgeInsets.only(bottom: gap),
                          padding: const EdgeInsets.only(left: 10),
                          foregroundDecoration: sk.stitch ? _StitchBox(fg(i).withValues(alpha: 0.45), sk.tabR) : null,
                          decoration: BoxDecoration(
                            color: tab == i ? sk.tabOn : sk.tab,
                            borderRadius: BorderRadius.horizontal(right: Radius.circular(sk.tabR)),
                            border: sk.stitch ? Border.all(color: tab == i ? sk.tabOn : sk.tabLine, width: 1) : null,
                            boxShadow: sk.stitch ? [BoxShadow(color: sk.shadow.withValues(alpha: 0.22), blurRadius: 5)] : null,
                          ),
                          child: !_open
                              // 숨은 상태: 남은 좁은 자리에 아이콘만
                              ? Align(alignment: Alignment.centerRight, child: _Narrow(tr(tabs[i].name), fg(i), tab == i))
                              : tabs[i].id == 'home'
                                  ? Icon(tabs[i].icon, size: 23, color: fg(i))
                                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      Icon(tabs[i].icon, size: tabH < 60 ? 20 : 23, color: fg(i)),
                                      SizedBox(height: tabH < 56 ? 2 : 4),
                                      Text(tr(tabs[i].name),
                                          maxLines: 1,
                                          softWrap: false,
                                          textScaler: TextScaler.noScaling,
                                          style: TextStyle(fontSize: isKo ? 12.5 : 10.5, fontWeight: tab == i ? FontWeight.w700 : FontWeight.w500, color: fg(i), letterSpacing: -0.4)),
                                    ]),
                        ),
                      ),
                  ]),
                ),
                // 설정 (바탕 고르기·내보내기·안내) — 대표님 11-29: 점 세 개만으로는 못 찾음 → 글자가 있는 탭으로
                Positioned(
                  right: 6,
                  bottom: 18,
                  child: GestureDetector(
                    onTap: () {
                      _show();
                      widget.onMore();
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 54,
                      height: 50,
                      padding: const EdgeInsets.only(left: 10),
                      foregroundDecoration: sk.stitch ? _StitchBox(sk.tabFg.withValues(alpha: 0.35), sk.tabR) : null,
                      decoration: BoxDecoration(
                        color: kField,
                        borderRadius: BorderRadius.horizontal(right: Radius.circular(sk.tabR)),
                        border: Border.all(color: sk.stitch ? sk.tabLine : kLineDark, width: 1),
                        boxShadow: sk.stitch ? [BoxShadow(color: sk.shadow.withValues(alpha: 0.22), blurRadius: 5)] : null,
                      ),
                      child: !_open
                          ? Align(alignment: Alignment.centerRight, child: _Narrow(tr('설정'), kInk, false))
                          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.settings_outlined, size: 18, color: kInk),
                              SizedBox(height: 3),
                              Text(tr('설정'), maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: isKo ? 12.5 : 9.5, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.4)),
                            ]),
                    ),
                  ),
                ),
                // 종이 (탭이 숨으면 오른쪽으로 넓어진다). 종이를 만지면 탭은 바로 숨는다.
                AnimatedPositioned(
                  duration: dur,
                  curve: Curves.easeOut,
                  left: bleed ? -1 : 12,
                  top: paperTop,
                  right: _open ? 50 : 30,
                  bottom: paperBottom,
                  child: Listener(
                    onPointerDown: (_) => _hide(),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: kPaper,
                        borderRadius: bleed ? BorderRadius.horizontal(right: Radius.circular(sk.paperR)) : BorderRadius.circular(sk.paperR),
                        border: Border.all(color: kLine, width: 1),
                        // 가죽 테마: 아래로 겹친 종이 두 장 + 겉장에 드리운 그늘
                        boxShadow: leather
                            ? [
                                BoxShadow(color: sk.shadow.withValues(alpha: 0.35), blurRadius: 10),
                                const BoxShadow(color: Color(0xFFD9C6A6), offset: Offset(0, 6), spreadRadius: -2),
                                const BoxShadow(color: Color(0xFFEBDCC2), offset: Offset(0, 3), spreadRadius: -1),
                              ]
                            : kShadow,
                      ),
                      child: widget.child,
                    ),
                  ),
                ),
                // 가죽 테마: 책갈피 끈 (종이 위쪽에 걸침)
                if (leather)
                  AnimatedPositioned(
                    duration: dur,
                    curve: Curves.easeOut,
                    top: paperTop - 6,
                    right: (_open ? 50 : 30) + 20,
                    child: IgnorePointer(child: CustomPaint(size: const Size(20, 34), painter: _Ribbon(sk.red))),
                  ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

// 숨은 탭에 남는 좁은 자리(24px): 아이콘 대신 이름을 세로로 (대표님 11-29)
class _Narrow extends StatelessWidget {
  final String name;
  final Color color;
  final bool bold;
  const _Narrow(this.name, this.color, this.bold);
  @override
  Widget build(BuildContext context) => !isKo
      ? SizedBox(
          width: 24,
          child: Center(
            child: RotatedBox(
              quarterTurns: 1,
              child: Text(name, maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 11.5, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color, letterSpacing: 0.1)),
            ),
          ),
        )
      : SizedBox(
        width: 24,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
          for (final ch in name.replaceAll(' ', '').split(''))
            Text(ch, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12, height: 1.18, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color)),
        ]),
      );
}

/// 종이 한 장의 바탕 (흰색 또는 하늘). 장마다 따로 깔아야 넘어갈 때 뒷장이 비치지 않는다.
class PaperBg extends StatelessWidget {
  final bool sky;
  final Widget child;
  const PaperBg({super.key, required this.sky, required this.child});
  @override
  Widget build(BuildContext context) {
    if (gSkin.deco == 'leather') return ColoredBox(color: kPaper, child: CustomPaint(painter: _Leaf(), child: child));
    return ColoredBox(color: kPaper, child: sky ? CustomPaint(painter: _Sky(), child: child) : child);
  }
}

// 하늘 바탕: 위쪽만 옅은 하늘색, 아래로 갈수록 흰색 + 흐린 구름 몇 점 (글 읽기를 방해하지 않게 아주 옅게)
class _Sky extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFCFE4FB), Color(0xFFE6F1FD), Color(0xFFFFFFFF)],
            stops: [0, 0.22, 0.5],
          ).createShader(r));
    final cloud = Paint()
      ..color = const Color(0xD9FFFFFF)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    void puff(double x, double y, double w) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.34), cloud);
      canvas.drawOval(Rect.fromCenter(center: Offset(x - w * 0.18, y - w * 0.1), width: w * 0.46, height: w * 0.3), cloud);
      canvas.drawOval(Rect.fromCenter(center: Offset(x + w * 0.12, y - w * 0.15), width: w * 0.5, height: w * 0.36), cloud);
    }

    puff(s.width * 0.78, 54, 150);
    puff(s.width * 0.3, 128, 110);
    puff(s.width * 0.92, 196, 90);
  }

  @override
  bool shouldRepaint(_Sky o) => false;
}

// ── 테마 그림 ─────────────────────────────────────────────

// 바깥: 한 가지 색
class _Flat extends CustomPainter {
  final Color c;
  _Flat(this.c);
  @override
  void paint(Canvas canvas, Size s) => canvas.drawRect(Offset.zero & s, Paint()..color = c);
  @override
  bool shouldRepaint(_Flat o) => o.c != c;
}

// 바깥: 가죽 (갈색 바탕에 밝고 어두운 잔 점을 흩어 결을 낸다. 늘 같은 자리에 찍히게 씨앗 고정)
class _Leather extends CustomPainter {
  final Color c;
  _Leather(this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(r, Paint()..color = c);
    final rnd = math.Random(7);
    final lite = Paint()..color = const Color(0x12FFE9CF);
    final dark = Paint()..color = const Color(0x16000000);
    final n = (s.width * s.height / 260).clamp(600, 6000).toInt();
    for (var i = 0; i < n; i++) {
      final o = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height);
      canvas.drawCircle(o, 0.6 + rnd.nextDouble() * 1.3, i.isEven ? lite : dark);
    }
    // 가장자리로 갈수록 살짝 어둡게
    canvas.drawRect(r, Paint()..shader = const RadialGradient(radius: 1.0, colors: [Color(0x00000000), Color(0x30000000)], stops: [0.55, 1]).createShader(r));
  }

  @override
  bool shouldRepaint(_Leather o) => o.c != c;
}

// 점선(바느질) 그리기
void _stitch(Canvas canvas, Path path, Color color, {double dash = 5, double gap = 3.5, double w = 1}) {
  final p = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;
  for (final m in path.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), p);
      d += dash + gap;
    }
  }
}

// 겉장: 짙은 가죽 판 + 테두리 바느질
class _Board extends CustomPainter {
  final double r;
  _Board(this.r);
  @override
  void paint(Canvas canvas, Size s) {
    final rr = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(r));
    canvas.drawRRect(rr.shift(const Offset(0, 2)), Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawRRect(rr, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6A4330), Color(0xFF55331F)]).createShader(Offset.zero & s));
    _stitch(canvas, Path()..addRRect(rr.deflate(4.5)), const Color(0xCCE9CDA0), w: 1.1);
  }

  @override
  bool shouldRepaint(_Board o) => o.r != r;
}

// 탭 안쪽 바느질 선 (오른쪽만 둥근 상자)
class _StitchBox extends Decoration {
  final Color color;
  final double r;
  const _StitchBox(this.color, this.r);
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _StitchBoxPainter(this);
}

class _StitchBoxPainter extends BoxPainter {
  final _StitchBox d;
  _StitchBoxPainter(this.d);
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration cfg) {
    final s = cfg.size;
    if (s == null) return;
    // 왼쪽은 종이 밑으로 들어가므로 선을 화면 밖까지 빼 둔다
    final rect = Rect.fromLTRB(offset.dx - 6, offset.dy + 3.5, offset.dx + s.width - 3.5, offset.dy + s.height - 3.5);
    final rr = RRect.fromRectAndCorners(rect, topRight: Radius.circular(math.max(d.r - 3.5, 2)), bottomRight: Radius.circular(math.max(d.r - 3.5, 2)));
    canvas.save();
    canvas.clipRect(offset & s);
    _stitch(canvas, Path()..addRRect(rr), d.color, dash: 3.5, gap: 2.8, w: 0.9);
    canvas.restore();
  }
}

// 책갈피 끈
class _Ribbon extends CustomPainter {
  final Color c;
  _Ribbon(this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(s.width / 2, s.height - 7)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(p.shift(const Offset(1, 1.5)), Paint()
      ..color = const Color(0x40000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
    canvas.drawPath(p, Paint()..shader = LinearGradient(colors: [Color.lerp(c, const Color(0xFF000000), 0.18)!, c, Color.lerp(c, const Color(0xFF000000), 0.1)!], stops: const [0, 0.45, 1]).createShader(Offset.zero & s));
    _stitch(canvas, Path()..moveTo(3, 2)..lineTo(3, s.height - 6), const Color(0x66FFFFFF), dash: 2.5, gap: 2.5, w: 0.7);
    _stitch(canvas, Path()..moveTo(s.width - 3, 2)..lineTo(s.width - 3, s.height - 6), const Color(0x66FFFFFF), dash: 2.5, gap: 2.5, w: 0.7);
  }

  @override
  bool shouldRepaint(_Ribbon o) => o.c != c;
}

// 종이 오른쪽 아래의 옅은 잎 그림 (글 읽기를 방해하지 않게 아주 옅게)
class _Leaf extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final fill = Paint()..color = const Color(0x2EB79B6E);
    final stem = Paint()
      ..color = const Color(0x3AB79B6E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    void leaf(Offset at, double len, double ang) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(ang);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.5, -len * 0.32, len, 0)
        ..quadraticBezierTo(len * 0.5, len * 0.32, 0, 0);
      canvas.drawPath(p, fill);
      canvas.restore();
    }

    void branch(Offset base, double h, double lean, double k) {
      final top = base + Offset(lean, -h);
      final ctl = base + Offset(lean * 0.15, -h * 0.6);
      canvas.drawPath(Path()..moveTo(base.dx, base.dy)..quadraticBezierTo(ctl.dx, ctl.dy, top.dx, top.dy), stem);
      for (var i = 1; i <= 4; i++) {
        final t = i / 4.6;
        final x = (1 - t) * (1 - t) * base.dx + 2 * (1 - t) * t * ctl.dx + t * t * top.dx;
        final y = (1 - t) * (1 - t) * base.dy + 2 * (1 - t) * t * ctl.dy + t * t * top.dy;
        final len = (34 - i * 4) * k;
        leaf(Offset(x, y), len, -0.5 - i * 0.05);
        leaf(Offset(x, y), len, -2.5 + i * 0.05);
      }
      leaf(top, 26 * k, -1.35);
    }

    branch(Offset(s.width - 58, s.height + 6), 150, 26, 1);
    branch(Offset(s.width - 112, s.height + 8), 96, -22, 0.74);
  }

  @override
  bool shouldRepaint(_Leaf o) => false;
}
