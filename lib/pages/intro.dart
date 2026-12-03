// 첫 화면(인트로) — 대표님 12-03: 실사 가죽 수첩은 앱 안의 아기자기한 그림과 따로 놀아 바꿈.
// 니즈콕 시작 화면처럼 가운데 노트(앱 아이콘의 크림색 입체 수첩 — assets/art/intro_note.png) 하나를 두고,
// 둘레에 아임노트가 하는 것들(메모·할 일·일정·입출금·살 것·명함·기념일·알람·일기·북마크·보관 — 앱 안 입체 그림 그대로)이
// 하나씩 떠오른다. 바탕은 밝은 하늘빛(어둡지 않게), 노트는 살짝 비스듬. 앱 이름은 노트 표지 위에 「I'm Note」(글로벌이라 영문).
// 다이어리를 내세우는 글은 넣지 않음. 앱을 켤 때 한 번, 약 2.3초. 누르면 바로 넘어감. 화면 확인용 주소(?…)로 열면 건너뜀.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

bool introDone = Uri.base.queryParameters.isNotEmpty && Uri.base.queryParameters['intro'] == null;

/// 화면 확인용: ?intro=hold 면 다 떠오른 채로 멈춰 둔다
final bool _hold = Uri.base.queryParameters['intro'] == 'hold';

/// 인트로 바탕 위·아래 색 (휴대폰 상태 줄·아래 단추 줄도 이 색으로 — main.dart)
const kIntroTop = Color(0xFFE6EFFF);
const kIntroBottom = Color(0xFFF6F2FF);

// 그리는 판(752×1344, 화면에 맞춰 줄어듦)
const double _kW = 752, _kH = 1344;
const Offset _kNote = Offset(376, 610); // 노트 가운데
const double _kNoteW = 400;
const double _kTilt = -0.07; // 노트 기울기(라디안)

// 둘레 그림: (그림 이름, 노트 가운데에서 떨어진 자리, 크기)
const _kOrbit = <(String, Offset, double)>[
  ('memo', Offset(-268, -300), 132),
  ('cal', Offset(10, -392), 118),
  ('todo', Offset(262, -318), 124),
  ('money', Offset(-318, -60), 112),
  ('shop', Offset(318, -40), 120),
  ('card', Offset(-300, 210), 116),
  ('dday', Offset(296, 230), 112),
  ('alarm', Offset(-150, 382), 100),
  ('diary', Offset(150, 384), 104),
  ('link', Offset(-110, -430), 78),
  ('keep', Offset(130, 300), 0), // 노트와 겹쳐 빼 둠(크기 0)
];

class IntroOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const IntroOverlay({super.key, required this.onDone});
  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay> with TickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();
  late final AnimationController out = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  late final AnimationController float = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (!_hold) _t = Timer(const Duration(milliseconds: 1850), _leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/art/intro_note.png'), context);
    for (final o in _kOrbit) {
      if (o.$3 > 0) precacheImage(AssetImage('assets/art/a_${o.$1}.png'), context);
    }
  }

  void _leave() {
    if (out.isAnimating || out.isCompleted) return;
    _t?.cancel();
    out.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _t?.cancel();
    a.dispose();
    out.dispose();
    float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Animation<double> part(double s, double e, [Curve c = Curves.easeOutCubic]) => CurvedAnimation(parent: a, curve: Interval(s, e, curve: c));
    final note = part(0, 0.42, Curves.easeOutBack);
    final title = part(0.3, 0.62);
    final sub = part(0.55, 0.85);
    final leave = CurvedAnimation(parent: out, curve: Curves.easeInCubic);
    final icons = [for (final o in _kOrbit) o].where((o) => o.$3 > 0).toList();

    return GestureDetector(
      onTap: _hold ? null : _leave,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: Listenable.merge([a, out, float]),
          builder: (context, _) {
            final t = float.value * 2 * math.pi;
            return Opacity(
              opacity: 1 - leave.value,
              child: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kIntroTop, Color(0xFFF2F5FF), kIntroBottom])),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _kW,
                    height: _kH,
                    child: Transform.scale(
                      scale: 1 + 0.18 * leave.value,
                      child: Stack(clipBehavior: Clip.none, children: [
                        // 옅은 반짝이·동그라미 (바탕 꾸밈, 아주 옅게)
                        for (final (i, d) in const [(0, Offset(90, 170)), (1, Offset(660, 220)), (2, Offset(70, 1010)), (3, Offset(690, 1060)), (4, Offset(560, 1180)), (5, Offset(170, 1220))].indexed)
                          Positioned(
                            left: d.$2.dx - 9,
                            top: d.$2.dy - 9 + 6 * math.sin(t + i),
                            child: Opacity(opacity: 0.55 * title.value, child: Icon(i.isEven ? Icons.auto_awesome : Icons.circle, size: i.isEven ? 22 : 9, color: i.isEven ? const Color(0xFFB9C9F2) : const Color(0xFFD6C9F5))),
                          ),
                        // 둘레의 기능 그림들 — 하나씩 튀어나와 살짝 둥실
                        for (final (i, o) in icons.indexed)
                          Builder(builder: (context) {
                            final s = (i * 0.045).clamp(0.0, 0.5);
                            final p = part(0.18 + s, 0.52 + s, Curves.easeOutBack).value;
                            final pos = _kNote + o.$2 * (0.55 + 0.45 * p.clamp(0.0, 1.0)) + Offset(0, 7 * math.sin(t + i * 0.9));
                            return Positioned(
                              left: pos.dx - o.$3 / 2,
                              top: pos.dy - o.$3 / 2,
                              child: Opacity(
                                opacity: p.clamp(0.0, 1.0),
                                child: Transform.scale(scale: 0.4 + 0.6 * p, child: Image.asset('assets/art/a_${o.$1}.png', width: o.$3, height: o.$3, filterQuality: FilterQuality.medium)),
                              ),
                            );
                          }),
                        // 가운데 노트 + 표지 위 앱 이름
                        Positioned(
                          left: _kNote.dx - _kNoteW / 2,
                          top: _kNote.dy - _kNoteW / 2 + 5 * math.sin(t + 2),
                          width: _kNoteW,
                          height: _kNoteW,
                          child: Opacity(
                            opacity: note.value.clamp(0.0, 1.0),
                            child: Transform.rotate(
                              angle: _kTilt,
                              child: Transform.scale(
                                scale: 0.7 + 0.3 * note.value,
                                child: Stack(alignment: Alignment.center, children: [
                                  // 노트 아래 옅은 그림자
                                  Positioned(
                                    bottom: 2,
                                    child: Container(width: 280, height: 26, decoration: BoxDecoration(borderRadius: BorderRadius.circular(40), boxShadow: const [BoxShadow(color: Color(0x332A4BA8), blurRadius: 30, spreadRadius: 4)])),
                                  ),
                                  Image.asset('assets/art/intro_note.png', width: _kNoteW, height: _kNoteW, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
                                  // 표지(크림색) 가운데에 이름 — 고리 쪽을 피해 오른쪽으로 조금
                                  Positioned(
                                    left: 108,
                                    right: 74,
                                    top: 150,
                                    child: Opacity(
                                      opacity: title.value,
                                      child: Transform.translate(
                                        offset: Offset(0, 10 * (1 - title.value)),
                                        child: const FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text.rich(
                                            TextSpan(children: [
                                              TextSpan(text: "I'm ", style: TextStyle(fontWeight: FontWeight.w300)),
                                              TextSpan(text: 'Note', style: TextStyle(fontWeight: FontWeight.w700)),
                                            ]),
                                            style: TextStyle(fontSize: 54, letterSpacing: 0.5, height: 1.1, color: Color(0xFF26407F), decoration: TextDecoration.none),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 108,
                                    right: 74,
                                    top: 222,
                                    child: Opacity(
                                      opacity: sub.value,
                                      child: Center(child: Container(width: 42, height: 3, decoration: BoxDecoration(color: const Color(0xFFFFC93C), borderRadius: BorderRadius.circular(2)))),
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                        ),
                        // 아래 한 줄 (영문 — 어느 나라든 같은 글)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 1130,
                          child: Opacity(
                            opacity: sub.value,
                            child: const Text('JOT IT DOWN, THE MOMENT IT HITS', textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w500, letterSpacing: 3.4, color: Color(0xFF7D8DB8), decoration: TextDecoration.none)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
