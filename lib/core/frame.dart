// 데이콕 틀 — 흰 종이 한 장 + 오른쪽 색인 탭
// 대표님 11-29: 실사 다이어리가 아니라 깔끔한 디지털 화면. 옆에 색인 탭만 붙여 다이어리 느낌을 준다.
//   휴대폰에서는 종이가 왼쪽 화면 밖까지 이어진 것처럼 (글 쓰는 자리가 넓게).
//   고른 탭은 짙은 바탕 + 밝은 글.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'feature.dart';
import 'icons.dart';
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

// 탭 숨김 (대표님 11-29): 탭은 다 보이다가, 종이(내용)를 만지면 종이가 넓어지며 탭은 반쯤만 남는다. 저절로 줄지는 않는다.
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

  // 시간이 지났다고 저절로 줄지는 않는다. 내용(종이)에 손이 갈 때만 줄어든다 (대표님 11-29)
  void _later() {
    _t?.cancel();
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
    final leather = sk.board != null; // 겉장이 있는 테마 (종이 둘레를 조금 더 띄운다)
    return CustomPaint(
      painter: _Cover(sk.cover, sk.coverTo, sk.grain),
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
              final paperTop = sk.clip ? 34.0 : (bleed ? (leather ? 10.0 : 6.0) : 12.0); // 집게가 있으면 집게 자리만큼 내린다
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
                    child: CustomPaint(painter: _Board(sk.paperR + 8, sk.board!, sk.boardTo ?? sk.board!, sk.boardStitch)),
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
                          foregroundDecoration: sk.tabStitch ? _StitchBox(fg(i).withValues(alpha: 0.45), sk.tabR) : null,
                          decoration: BoxDecoration(
                            color: tab == i ? sk.tabOn : (sk.pastelTabs ? tabs[i].color : sk.tab),
                            borderRadius: BorderRadius.horizontal(right: Radius.circular(sk.tabR)),
                            border: (sk.tabStitch || sk.moreTab != null) ? Border.all(color: tab == i ? sk.tabOn : sk.tabLine, width: 1) : null,
                            boxShadow: sk.tabShadow ? [BoxShadow(color: sk.shadow.withValues(alpha: sk.tabStitch ? 0.22 : 0.13), blurRadius: 5)] : null,
                          ),
                          child: !_open
                              // 숨은 상태: 남은 좁은 자리에 아이콘만
                              ? Align(alignment: Alignment.centerRight, child: _Narrow(tr(tabs[i].name), fg(i), tab == i))
                              : tabs[i].id == 'home'
                                  ? Center(child: DkIcon(tabs[i].id, size: 23, color: fg(i), fallback: tabs[i].icon))
                                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      DkIcon(tabs[i].id, size: tabH < 60 ? 20 : 23, color: fg(i), fallback: tabs[i].icon),
                                      SizedBox(height: tabH < 56 ? 2 : 4),
                                      // 번역하면 글자 수가 달라진다: 탭 너비(42)를 넘으면 글자를 줄여서 한 줄에 맞춘다
                                      SizedBox(
                                        width: 42,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(tr(tabs[i].name),
                                              maxLines: 1,
                                              softWrap: false,
                                              textScaler: TextScaler.noScaling,
                                              style: TextStyle(fontSize: isKo ? 12.5 : 11, fontWeight: tab == i ? FontWeight.w700 : FontWeight.w500, color: fg(i), letterSpacing: isKo ? -0.4 : -0.2)),
                                        ),
                                      ),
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
                      foregroundDecoration: sk.tabStitch ? _StitchBox(sk.tabFg.withValues(alpha: 0.35), sk.tabR) : null,
                      decoration: BoxDecoration(
                        color: sk.moreTab ?? kField,
                        borderRadius: BorderRadius.horizontal(right: Radius.circular(sk.tabR)),
                        border: Border.all(color: sk.moreTab != null ? sk.tabLine : (sk.tabStitch ? sk.tabLine : kLineDark), width: 1),
                        boxShadow: sk.tabShadow ? [BoxShadow(color: sk.shadow.withValues(alpha: sk.tabStitch ? 0.22 : 0.13), blurRadius: 5)] : null,
                      ),
                      child: !_open
                          ? Align(alignment: Alignment.centerRight, child: _Narrow(tr('설정'), sk.moreTabFg ?? kInk, false))
                          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.settings_outlined, size: 18, color: sk.moreTabFg ?? kInk),
                              SizedBox(height: 3),
                              SizedBox(width: 42, child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('설정'), maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: isKo ? 12.5 : 11, fontWeight: FontWeight.w500, color: sk.moreTabFg ?? kInk, letterSpacing: -0.4)))),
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
                                BoxShadow(color: sk.shadow.withValues(alpha: sk.grain ? 0.35 : 0.16), blurRadius: 10),
                                if (sk.edge2 != null) BoxShadow(color: sk.edge2!, offset: const Offset(0, 6), spreadRadius: -2),
                                if (sk.edge1 != null) BoxShadow(color: sk.edge1!, offset: const Offset(0, 3), spreadRadius: -1),
                              ]
                            : kShadow,
                      ),
                      child: widget.child,
                    ),
                  ),
                ),
                // 스프링 고리 (종이 왼쪽 끝)
                if (sk.rings)
                  Positioned(left: bleed ? 0 : 4, top: paperTop + 34, bottom: paperBottom + 30, width: 20, child: const IgnorePointer(child: CustomPaint(painter: _Rings()))),
                // 집게 (종이 위쪽 가운데를 문다)
                if (sk.clip)
                  AnimatedPositioned(
                    duration: dur,
                    curve: Curves.easeOut,
                    top: paperTop - 30,
                    left: 0,
                    right: _open ? 50 : 30,
                    child: const IgnorePointer(child: Center(child: CustomPaint(size: Size(58, 46), painter: _Clip()))),
                  ),
                // 책갈피 끈 (종이 위쪽에 걸침)
                if (sk.ribbon)
                  AnimatedPositioned(
                    duration: dur,
                    curve: Curves.easeOut,
                    top: paperTop - 6,
                    right: (_open ? 50 : 30) + 20,
                    child: IgnorePointer(child: CustomPaint(size: const Size(20, 34), painter: _Ribbon(sk.ribbonColor ?? sk.red, sk.ribbonStar))),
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

/// 종이 한 장의 바탕 (테마의 종이 색 + 그림). 장마다 따로 깔아야 넘어갈 때 뒷장이 비치지 않는다.
/// 위쪽 띠가 있는 테마에서는 띠가 글과 함께 밀려 올라가도록 스크롤을 따라간다.
class PaperBg extends StatefulWidget {
  final Widget child;
  final bool home; // 홈 장인가 (위쪽 그림을 홈에만 까는 테마가 있다)
  const PaperBg({super.key, required this.child, this.home = false});
  @override
  State<PaperBg> createState() => _PaperBgState();
}

class _PaperBgState extends State<PaperBg> {
  final _y = ValueNotifier<double>(0);

  @override
  void dispose() {
    _y.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sk = gSkin;
    Widget body = widget.child;
    final band = sk.bandFrom != null;
    if (band) {
      body = NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0 && n.metrics.axis == Axis.vertical) _y.value = n.metrics.pixels;
          return false;
        },
        child: OnBand(child: body),
      );
    }
    // 위쪽 그림을 홈에만 까는 테마(남색 노트 — 대표님 11-30): 다른 장에서는 그림 없이 종이만
    final art = sk.artTop != null && (!sk.artHomeOnly || widget.home) ? sk.artTop : null;
    if (band || sk.wave || art != null || sk.artBottom != null) {
      body = Stack(fit: StackFit.expand, children: [
        if (band)
          ValueListenableBuilder<double>(
            valueListenable: _y,
            builder: (_, y, __) => Positioned(top: -y.clamp(-400.0, 400.0), left: 0, right: 0, height: kBandH + 16, child: IgnorePointer(child: CustomPaint(painter: _Band(sk.bandFrom!, sk.bandTo ?? sk.bandFrom!, sk.paper)))),
          ),
        if (sk.wave) const Positioned(left: 0, right: 0, bottom: 0, height: 190, child: IgnorePointer(child: CustomPaint(painter: _Wave()))),
        if (art != null && sk.artHomeOnly) Positioned(top: 0, left: 0, right: 0, child: IgnorePointer(child: Opacity(opacity: sk.artFade, child: Image.asset(art, fit: BoxFit.fitWidth, filterQuality: FilterQuality.medium))))
        else if (art != null) Positioned(top: 0, right: sk.artTopRight, width: sk.artTopW, child: IgnorePointer(child: Opacity(opacity: sk.artFade, child: Image.asset(art, fit: BoxFit.fitWidth, filterQuality: FilterQuality.medium)))),
        if (sk.artBottom != null) Positioned(bottom: 4, right: 2, width: 176, child: IgnorePointer(child: Opacity(opacity: sk.artFade, child: Image.asset(sk.artBottom!, fit: BoxFit.fitWidth, filterQuality: FilterQuality.medium)))),
        body,
      ]);
    }
    if (sk.leaf) body = CustomPaint(painter: _Leaf(), child: body);
    if (sk.paperFade) {
      return DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kPaper, kPaper, kField], stops: const [0, 0.45, 1])),
        child: body,
      );
    }
    return ColoredBox(color: kPaper, child: body);
  }
}

// ── 테마 그림 ─────────────────────────────────────────────

// 바깥: 한 가지 색, 또는 아래로 번지는 색, 또는 가죽 결
//   가죽 결 = 밝고 어두운 잔 점을 흩어 낸다. 늘 같은 자리에 찍히게 씨앗 고정.
class _Cover extends CustomPainter {
  final Color c;
  final Color? to;
  final bool grain;
  _Cover(this.c, this.to, this.grain);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    if (to != null) {
      canvas.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c, to!]).createShader(r));
    } else {
      canvas.drawRect(r, Paint()..color = c);
    }
    if (!grain) return;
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
  bool shouldRepaint(_Cover o) => o.c != c || o.to != to || o.grain != grain;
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
  final Color a;
  final Color b;
  final Color st;
  _Board(this.r, this.a, this.b, this.st);
  @override
  void paint(Canvas canvas, Size s) {
    final rr = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(r));
    canvas.drawRRect(rr.shift(const Offset(0, 2)), Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawRRect(rr, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b]).createShader(Offset.zero & s));
    _stitch(canvas, Path()..addRRect(rr.deflate(4.5)), st, w: 1.1);
  }

  @override
  bool shouldRepaint(_Board o) => o.r != r || o.a != a || o.b != b || o.st != st;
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
  final bool star;
  _Ribbon(this.c, this.star);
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
    if (star) {
      final st = Path();
      final c0 = Offset(s.width / 2, s.height * 0.42);
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? 5.2 : 2.2;
        final a = -math.pi / 2 + i * math.pi / 5;
        final p = c0 + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? st.moveTo(p.dx, p.dy) : st.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(st..close(), Paint()..color = const Color(0xFFFFFFFF));
    }
  }

  @override
  bool shouldRepaint(_Ribbon o) => o.c != c || o.star != star;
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

// 밤하늘 띠: 남색 하늘 + 초승달 + 겹친 산 + 아래로 종이 색에 스며듦
class _Band extends CustomPainter {
  final Color a;
  final Color b;
  final Color paper;
  _Band(this.a, this.b, this.paper);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b]).createShader(r));
    // 산 (뒤쪽은 옅게, 앞쪽은 조금 짙게)
    void ridge(List<double> ys, double base, Color c) {
      final p = Path()..moveTo(0, s.height);
      for (var i = 0; i < ys.length; i++) {
        p.lineTo(s.width * i / (ys.length - 1), base - ys[i]);
      }
      p
        ..lineTo(s.width, s.height)
        ..close();
      canvas.drawPath(p, Paint()..color = c);
    }

    final h = s.height - 16;
    ridge(const [6, 10, 7, 14, 22, 16, 26, 34, 24, 30, 20, 26, 18], h - 8, Color.lerp(b, const Color(0xFFFFFFFF), 0.10)!);
    ridge(const [2, 5, 3, 8, 6, 12, 18, 12, 20, 14, 10, 16, 8], h + 2, Color.lerp(b, const Color(0xFFFFFFFF), 0.22)!);
    // 초승달
    final c = Offset(s.width - 46, 30);
    final moon = Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: c, radius: 12)), Path()..addOval(Rect.fromCircle(center: c + const Offset(-6, -4), radius: 11)));
    canvas.drawPath(moon, Paint()
      ..color = const Color(0x55FFE2A8)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(moon, Paint()..color = const Color(0xFFFFE9BC));
    // 아래: 안개처럼 종이 색으로
    final f = Rect.fromLTWH(0, s.height - 30, s.width, 30);
    canvas.drawRect(f, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [paper.withValues(alpha: 0), paper], stops: const [0, 0.85]).createShader(f));
  }

  @override
  bool shouldRepaint(_Band o) => o.a != a || o.b != b || o.paper != paper;
}

// 금색 집게 (위는 철사 고리, 아래는 종이를 문 몸통)
class _Clip extends CustomPainter {
  const _Clip();
  @override
  void paint(Canvas canvas, Size s) {
    final cx = s.width / 2;
    final wire = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(colors: [Color(0xFFB8922E), Color(0xFFF2D675), Color(0xFFB8922E)]).createShader(Offset.zero & s);
    final loop = Path()
      ..moveTo(cx - 13, 30)
      ..cubicTo(cx - 13, 16, cx - 9, 13, cx - 5, 9)
      ..arcToPoint(Offset(cx + 5, 9), radius: const Radius.circular(6.5), clockwise: true)
      ..cubicTo(cx + 9, 13, cx + 13, 16, cx + 13, 30);
    canvas.drawPath(loop, wire);
    final body = RRect.fromRectAndCorners(Rect.fromLTWH(cx - 27, 28, 54, 16), topLeft: const Radius.circular(5), topRight: const Radius.circular(5), bottomLeft: const Radius.circular(2), bottomRight: const Radius.circular(2));
    canvas.drawRRect(body.shift(const Offset(0, 1.5)), Paint()
      ..color = const Color(0x40000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
    canvas.drawRRect(body, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF4DC83), Color(0xFFD9B548), Color(0xFFBE9A32)], stops: [0, 0.55, 1]).createShader(body.outerRect));
    canvas.drawLine(Offset(cx - 22, 32), Offset(cx + 22, 32), Paint()
      ..color = const Color(0x80FFF6CF)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_Clip o) => false;
}

// 스프링 고리: 종이 왼쪽 끝에 일정한 간격으로 (구멍 + 은색 고리)
class _Rings extends CustomPainter {
  const _Rings();
  @override
  void paint(Canvas canvas, Size s) {
    const step = 37.0;
    final n = (s.height / step).floor();
    final pad = (s.height - n * step) / 2;
    for (var i = 0; i <= n; i++) {
      final y = pad + i * step;
      canvas.drawCircle(Offset(13, y), 3.2, Paint()..color = const Color(0xFF3A4252));
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(-6, y - 3, 20, 6), const Radius.circular(3));
      canvas.drawRRect(r.shift(const Offset(0, 1.2)), Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5));
      canvas.drawRRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF2F3F5), Color(0xFF9AA0AB), Color(0xFF5E6470)], stops: [0, 0.6, 1]).createShader(r.outerRect));
    }
  }

  @override
  bool shouldRepaint(_Rings o) => false;
}

// 검정 테마 아래쪽: 어두운 언덕 두 겹 + 금빛 선 한 줄 — 살짝만 보이게 (대표님 11-29: 너무 잘 보이면 안 됨)
class _Wave extends CustomPainter {
  const _Wave();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final back = Path()
      ..moveTo(0, h * 0.42)
      ..cubicTo(w * 0.25, h * 0.30, w * 0.45, h * 0.78, w * 0.72, h * 0.62)
      ..cubicTo(w * 0.86, h * 0.54, w * 0.95, h * 0.44, w, h * 0.40)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x14FFFFFF), Color(0x03FFFFFF)]).createShader(Offset.zero & s));
    final front = Path()
      ..moveTo(0, h * 0.98)
      ..cubicTo(w * 0.35, h * 0.80, w * 0.55, h * 0.72, w, h * 0.16)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0x660E0E10));
    final line = Path()
      ..moveTo(w * 0.05, h * 0.97)
      ..cubicTo(w * 0.38, h * 0.80, w * 0.56, h * 0.71, w, h * 0.16);
    final g = const LinearGradient(colors: [Color(0x00E2B45C), Color(0x73F1CF85), Color(0x26E2B45C)], stops: [0, 0.7, 1]).createShader(Offset.zero & s);
    canvas.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = g
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..shader = g);
  }

  @override
  bool shouldRepaint(_Wave o) => false;
}
