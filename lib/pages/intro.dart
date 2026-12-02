// 첫 화면(인트로) — 대표님 12-02: 펼치기 전 「닫힌 노트 겉표지」로 시작.
// 남색 가죽 수첩(살짝 비스듬, 오른쪽 색인 탭, 노란 책갈피 끈 — assets/art/intro_cover.jpg, 힉스필드)
// 위에 금박 느낌 영문 로고 「I'm Note」가 떠오르고(대표님 12-02: 글로벌 앱이라 표지 글자는 어느 나라든 영문 하나), 잠깐 뒤 표지 쪽으로 다가가며 앱이 열림.
// 너무 귀여운 그림은 피함(대표님 12-02). 앱을 켤 때 한 번, 약 2.2초. 누르면 바로 넘어감.
// 화면 확인용 주소(?…)로 열면 건너뜀.
import 'dart:async';

import 'package:flutter/material.dart';


bool introDone = Uri.base.queryParameters.isNotEmpty;

// 그림(752×1344) 안 표지 자리 — 제목을 표지 기울기에 맞춰 얹음.
const double _kW = 752, _kH = 1344;
const Offset _kTitleAt = Offset(372, 440); // 표지 위쪽 1/3 가운데
const double _kTilt = -0.075; // 표지 윗변 기울기(라디안)

class IntroOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const IntroOverlay({super.key, required this.onDone});
  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay> with TickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();
  late final AnimationController out = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 1750), _leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/art/intro_cover.jpg'), context);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Animation<double> part(double s, double e, [Curve c = Curves.easeOutCubic]) => CurvedAnimation(parent: a, curve: Interval(s, e, curve: c));
    final book = part(0, 0.45);
    final title = part(0.25, 0.65);
    final sub = part(0.4, 0.8);
    final shine = part(0.45, 1.0, Curves.easeInOut);
    final leave = CurvedAnimation(parent: out, curve: Curves.easeInCubic);

    return GestureDetector(
      onTap: _leave,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: Listenable.merge([a, out]),
          builder: (context, _) {
            final zoom = (1.03 - 0.03 * book.value) * (1 + 0.22 * leave.value);
            return Opacity(
              opacity: 1 - leave.value,
              child: Container(
                // 그림 위·아래 끝 색과 이어지게(화면 비율이 달라도 이음매 없이)
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1B2435), Color(0xFF182030)]),
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _kW,
                    height: _kH,
                    child: Transform.scale(
                      scale: zoom,
                      alignment: const Alignment(0.0, -0.1),
                      child: Opacity(
                        opacity: book.value,
                        child: Stack(children: [
                          Image.asset('assets/art/intro_cover.jpg', width: _kW, height: _kH, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                          Positioned(
                            left: _kTitleAt.dx - 300,
                            top: _kTitleAt.dy - 60,
                            width: 600,
                            child: Transform.rotate(
                              angle: _kTilt,
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Opacity(
                                  opacity: title.value,
                                  child: Transform.translate(
                                    offset: Offset(0, 14 * (1 - title.value)),
                                    child: _Foil(
                                      shine: shine.value,
                                      child: const Text.rich(
                                        TextSpan(children: [
                                          TextSpan(text: "I'm ", style: TextStyle(fontWeight: FontWeight.w300)),
                                          TextSpan(text: 'Note', style: TextStyle(fontWeight: FontWeight.w700)),
                                        ]),
                                        style: TextStyle(fontSize: 70, letterSpacing: 1.5, height: 1.1, color: Colors.white, decoration: TextDecoration.none),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Opacity(
                                  opacity: sub.value,
                                  child: Container(width: 46, height: 1.4, color: const Color(0x99C9B27A)),
                                ),
                                const SizedBox(height: 14),
                                Opacity(
                                  opacity: sub.value * 0.85,
                                  child: Text('JOT IT DOWN, THE MOMENT IT HITS', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w400, letterSpacing: 3.2, color: Color(0xFFB9A877), decoration: TextDecoration.none)),
                                ),
                              ]),
                            ),
                          ),
                        ]),
                      ),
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

// 표지에 찍은 금박 글자 — 눌린 그림자 + 은은한 금색 + 빛이 한 번 스쳐 지나감.
class _Foil extends StatelessWidget {
  final double shine;
  final Widget child;
  const _Foil({required this.shine, required this.child});
  @override
  Widget build(BuildContext context) {
    final x = -1.6 + 3.2 * shine; // 빛줄기 위치(왼쪽 밖 → 오른쪽 밖)
    return Stack(children: [
      // 눌린 자국(아래쪽 어두운 그림자)
      Transform.translate(
        offset: const Offset(0, 2),
        child: ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xAA0B1220), BlendMode.srcIn), child: child),
      ),
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment(x - 0.6, -1),
          end: Alignment(x + 0.6, 1),
          colors: const [Color(0xFFB79E62), Color(0xFFE9D9A6), Color(0xFFB79E62)],
          stops: const [0.3, 0.5, 0.7],
          tileMode: TileMode.clamp,
        ).createShader(r),
        child: child,
      ),
    ]);
  }
}
