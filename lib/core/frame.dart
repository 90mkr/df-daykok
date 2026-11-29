// 데이콕 틀 — 흰 종이 한 장 + 오른쪽 색인 탭
// 대표님 11-29: 실사 다이어리가 아니라 깔끔한 디지털 화면. 옆에 색인 탭만 붙여 다이어리 느낌을 준다.
//   휴대폰에서는 종이가 왼쪽 화면 밖까지 이어진 것처럼 (글 쓰는 자리가 넓게).
//   고른 탭은 짙은 바탕 + 밝은 글.
import 'package:flutter/material.dart';

import 'theme.dart';

class DayFrame extends StatelessWidget {
  final Widget child;
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onMore;
  const DayFrame({super.key, required this.child, required this.tab, required this.onTab, required this.onMore});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: kCover,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(builder: (ctx, box) {
                final h = box.maxHeight;
                final bleed = MediaQuery.of(ctx).size.width < 600;
                final tabH = ((h - 96 - 86) / kTabs.length - 6).clamp(46.0, 76.0);
                return Stack(clipBehavior: Clip.none, children: [
                  // 색인 탭 (종이 뒤에서 오른쪽으로 나옴)
                  Positioned(
                    right: 6,
                    top: 96,
                    child: Column(children: [
                      for (var i = 0; i < kTabs.length; i++)
                        GestureDetector(
                          onTap: () => onTab(i),
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 54,
                            height: tabH,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.only(left: 10),
                            decoration: BoxDecoration(
                              color: tab == i ? kInk : kTabs[i].$3,
                              borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                            ),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(kTabs[i].$2, size: tabH < 60 ? 16 : 18, color: tab == i ? Colors.white : kInk),
                              const SizedBox(height: 4),
                              Text(kTabs[i].$1,
                                  style: TextStyle(fontSize: 11.5, fontWeight: tab == i ? FontWeight.w700 : FontWeight.w500, color: tab == i ? Colors.white : kInk, letterSpacing: -0.4)),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                  // 더 보기 (내보내기·안내)
                  Positioned(
                    right: 6,
                    bottom: 14,
                    child: GestureDetector(
                      onTap: onMore,
                      behavior: HitTestBehavior.opaque,
                      child: const SizedBox(width: 44, height: 44, child: Icon(Icons.more_horiz_rounded, size: 22, color: kSub)),
                    ),
                  ),
                  // 종이
                  Positioned(
                    left: bleed ? -1 : 12,
                    top: bleed ? 6 : 12,
                    right: 50,
                    bottom: bleed ? 6 : 12,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: bleed ? const BorderRadius.horizontal(right: Radius.circular(22)) : BorderRadius.circular(22),
                        border: Border.all(color: kLine, width: 1),
                        boxShadow: kShadow,
                      ),
                      child: child,
                    ),
                  ),
                ]);
              }),
            ),
          ),
        ),
      );
}
