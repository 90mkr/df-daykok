// 데이콕 틀 — 흰 종이 한 장 + 오른쪽 색인 탭
// 대표님 11-29: 실사 다이어리가 아니라 깔끔한 디지털 화면. 옆에 색인 탭만 붙여 다이어리 느낌을 준다.
//   휴대폰에서는 종이가 왼쪽 화면 밖까지 이어진 것처럼 (글 쓰는 자리가 넓게).
//   고른 탭은 짙은 바탕 + 밝은 글.
import 'l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import 'feature.dart';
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
    return ColoredBox(
      color: kCover,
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
              const gap = 2.0; // 탭 사이 (대표님 11-29: 2픽셀)
              final tabH = rest <= 0 ? 60.0 : ((h - 96 - 80 - (hasHome ? homeH + gap : 0)) / rest - gap).clamp(38.0, 76.0);
              const dur = Duration(milliseconds: 260);
              return Stack(clipBehavior: Clip.none, children: [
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
                          margin: const EdgeInsets.only(bottom: gap),
                          padding: const EdgeInsets.only(left: 10),
                          decoration: BoxDecoration(
                            color: tab == i ? kInk : kTab,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(6)),
                          ),
                          child: !_open
                              // 숨은 상태: 남은 좁은 자리에 아이콘만
                              ? Align(alignment: Alignment.centerRight, child: _Narrow(tr(tabs[i].name), Colors.white, tab == i))
                              : tabs[i].id == 'home'
                                  ? Icon(tabs[i].icon, size: 23, color: Colors.white)
                                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      Icon(tabs[i].icon, size: tabH < 60 ? 20 : 23, color: Colors.white),
                                      SizedBox(height: tabH < 56 ? 2 : 4),
                                      Text(tr(tabs[i].name),
                                          maxLines: 1,
                                          softWrap: false,
                                          textScaler: TextScaler.noScaling,
                                          style: TextStyle(fontSize: isKo ? 12.5 : 10.5, fontWeight: tab == i ? FontWeight.w700 : FontWeight.w500, color: Colors.white, letterSpacing: -0.4)),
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
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(6)),
                        border: Border.all(color: kLineDark, width: 1),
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
                  top: bleed ? 6 : 12,
                  right: _open ? 50 : 30,
                  bottom: bleed ? 6 : 12,
                  child: Listener(
                    onPointerDown: (_) => _hide(),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: bleed ? const BorderRadius.horizontal(right: Radius.circular(22)) : BorderRadius.circular(22),
                        border: Border.all(color: kLine, width: 1),
                        boxShadow: kShadow,
                      ),
                      child: widget.child,
                    ),
                  ),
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
  Widget build(BuildContext context) => ColoredBox(color: Colors.white, child: sky ? CustomPaint(painter: _Sky(), child: child) : child);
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
