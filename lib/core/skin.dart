// 테마(스킨) — 색·모양·꾸밈을 한곳에 모은다. 화면 코드는 kInk·kPaper 같은 이름만 쓰고, 값은 여기서 바뀐다.
// 새 테마를 넣으려면: 아래 kSkins 에 Skin 을 하나 더 올린다. (색만 다른 테마는 값만, 꾸밈이 있으면 deco 를 정하고 frame.dart 에 그림을 넣는다.)
// 유료 테마는 paid: true — 지금은 시험 중이라 모두 열려 있다.
import 'package:flutter/painting.dart';

class Skin {
  final String id;
  final String name; // 한국어 이름 (보여 줄 때 tr)
  final bool paid;

  // ── 색
  final Color ink; // 글자·단추
  final Color sub;
  final Color mute;
  final Color line;
  final Color lineDark;
  final Color accent; // 짚을 곳
  final Color red;
  final Color paper; // 종이
  final Color field; // 적는 칸·단추 바탕
  final Color soft; // 옅은 채움 (꺼진 단추 등)
  final Color off; // 꺼진 스위치
  final Color cover; // 종이 바깥
  final Color tab; // 색인 탭
  final Color tabFg;
  final Color tabOn; // 고른 탭
  final Color tabOnFg;
  final Color tabLine; // 탭 테두리 (없으면 투명)
  final Color shadow;

  // ── 모양
  final double paperR; // 종이 모서리
  final double tabR; // 탭 모서리
  final double tabGap; // 탭 사이
  final bool stitch; // 탭·겉장에 바느질 선
  final String deco; // 꾸밈: none · leather(가죽 겉장 + 책갈피 + 잎 그림)

  const Skin({
    required this.id,
    required this.name,
    this.paid = false,
    required this.ink,
    required this.sub,
    required this.mute,
    required this.line,
    required this.lineDark,
    required this.accent,
    required this.red,
    required this.paper,
    required this.field,
    required this.soft,
    required this.off,
    required this.cover,
    required this.tab,
    required this.tabFg,
    required this.tabOn,
    required this.tabOnFg,
    this.tabLine = const Color(0x00000000),
    required this.shadow,
    this.paperR = 22,
    this.tabR = 6,
    this.tabGap = 2,
    this.stitch = false,
    this.deco = 'none',
  });
}

const kSkins = <Skin>[
  // 기본: 깔끔한 흰 종이 + 청회색 탭 (하늘·검정 바탕은 이 테마 위에서 바뀐다)
  Skin(
    id: 'basic',
    name: '기본',
    ink: Color(0xFF1B2437),
    sub: Color(0xFF6B7385),
    mute: Color(0xFFA3A9B6),
    line: Color(0xFFE6E8EC),
    lineDark: Color(0xFFD5D9E0),
    accent: Color(0xFF2456E6),
    red: Color(0xFFE5484D),
    paper: Color(0xFFFFFFFF),
    field: Color(0xFFFFFFFF),
    soft: Color(0xFFEFF0F3),
    off: Color(0xFFD9DCE2),
    cover: Color(0xFFF0F1F3),
    tab: Color(0xFF5E7B80),
    tabFg: Color(0xFFFFFFFF),
    tabOn: Color(0xFF1B2437),
    tabOnFg: Color(0xFFFFFFFF),
    shadow: Color(0xFF1B2437),
  ),
  // 가죽 다이어리 (대표님 11-29 그림 기준): 갈색 가죽 겉장 + 크림색 종이 + 바느질한 가죽 탭
  Skin(
    id: 'leather',
    name: '가죽 다이어리',
    paid: true,
    ink: Color(0xFF3A2317),
    sub: Color(0xFF8A7767),
    mute: Color(0xFFB5A593),
    line: Color(0xFFE6D6BD),
    lineDark: Color(0xFFD8C3A3),
    accent: Color(0xFF3D6A8A),
    red: Color(0xFFC4412E),
    paper: Color(0xFFFBF3E4),
    field: Color(0xFFFEF9EF),
    soft: Color(0xFFEFE2CC),
    off: Color(0xFFDCCBB0),
    cover: Color(0xFF7B5540),
    tab: Color(0xFFF3DFBD),
    tabFg: Color(0xFF5A3521),
    tabOn: Color(0xFF4A2B1B),
    tabOnFg: Color(0xFFFFF6E6),
    tabLine: Color(0xFFD3B588),
    shadow: Color(0xFF2A160C),
    paperR: 26,
    tabR: 12,
    tabGap: 4,
    stitch: true,
    deco: 'leather',
  ),
];

/// 지금 테마
Skin gSkin = kSkins.first;

Skin skinOf(String id) => kSkins.firstWhere((s) => s.id == id, orElse: () => kSkins.first);
