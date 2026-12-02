// 첫 화면(인트로) — 대표님 12-02: 아임노트 이름·아이콘이 정해져 인트로를 다시 넣음.
// 앱을 켤 때 한 번만, 약 1.8초. 누르면 바로 넘어감. 화면 확인용 주소(?…)로 열면 건너뜀.
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/theme.dart';

bool introDone = Uri.base.queryParameters.isNotEmpty;

class IntroOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const IntroOverlay({super.key, required this.onDone});
  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay> with TickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final AnimationController out = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 1800), _leave);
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
    final pop = part(0, 0.55, Curves.easeOutBack);
    final name = part(0.35, 0.8);
    final sub = part(0.5, 0.95);
    return GestureDetector(
      onTap: _leave,
      child: FadeTransition(
        opacity: ReverseAnimation(out),
        child: Material(
          type: MaterialType.transparency,
          child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A44A8), Color(0xFF3F62D0), Color(0xFF6A8EF2)]),
          ),
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ScaleTransition(
              scale: Tween(begin: 0.6, end: 1.0).animate(pop),
              child: FadeTransition(
                opacity: part(0, 0.3),
                child: Container(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(34), boxShadow: const [BoxShadow(color: Color(0x40101A50), blurRadius: 30, offset: Offset(0, 10))]),
                  child: ClipRRect(borderRadius: BorderRadius.circular(34), child: Image.asset('assets/art/brand_icon.png', width: 132, height: 132, filterQuality: FilterQuality.medium)),
                ),
              ),
            ),
            const SizedBox(height: 26),
            FadeTransition(
              opacity: name,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(name),
                child: Text(tr(kAppName), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.8, decoration: TextDecoration.none)),
              ),
            ),
            const SizedBox(height: 8),
            FadeTransition(
              opacity: sub,
              child: Text(tr('떠오르면 탁, 내 노트에'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w300, color: Color(0xDDFFFFFF), letterSpacing: -0.2, decoration: TextDecoration.none)),
            ),
          ]),
        ),
        ),
      ),
    );
  }
}
