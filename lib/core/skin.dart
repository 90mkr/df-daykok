// 테마(스킨) — 색·모양·꾸밈을 한곳에 모은다. 화면 코드는 kInk·kPaper 같은 이름만 쓰고, 값은 여기서 바뀐다.
// 새 테마를 넣으려면: 아래 kSkins 에 Skin 을 하나 더 올린다. (색만 다른 테마는 값만, 꾸밈이 있으면 deco 를 정하고 frame.dart 에 그림을 넣는다.)
// 그림(수채화·사진 같은 것)은 코드로 못 그리므로 바탕이 투명한 그림 파일을 assets/skin/ 에 넣고 artTop·artBottom 에 적는다.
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
  final bool tabStitch; // 탭 안쪽 바느질 선
  final bool tabShadow; // 탭 그늘
  final bool pastelTabs; // 탭마다 다른 파스텔 색 (feature.dart 의 색)

  // ── 꾸밈
  final Color? coverTo; // 바깥을 아래로 갈수록 이 색으로
  final bool grain; // 바깥에 가죽 결
  final Color? board; // 종이를 감싼 겉장 (없으면 겉장 없음)
  final Color? boardTo;
  final Color boardStitch; // 겉장 바느질 선
  final Color? edge1; // 아래로 겹친 종이 두 장
  final Color? edge2;
  final bool ribbon; // 책갈피 끈
  final bool leaf; // 종이 아래 옅은 잎 그림
  final Color? bandFrom; // 종이 맨 위의 짙은 띠 (밤하늘). 띠 위의 제목 글자는 headInk 로 바뀐다
  final Color? bandTo;
  final Color? headInk;
  final Color? headSub;
  final bool clip; // 종이 위쪽 집게
  final Color? moreTab; // 설정 탭 색 (없으면 칸 색)
  final Color? moreTabFg;
  final bool dark; // 어두운 종이 (달력·시계 창도 어둡게)
  final Color onInk; // 짙은 단추 위의 글자
  final Color? ribbonColor; // 책갈피 색 (없으면 빨강)
  final bool ribbonStar; // 책갈피에 별
  final bool rings; // 왼쪽 스프링 고리
  final bool secChip; // 묶음 제목을 옅은 상자에
  final Color? secInk; // 묶음 제목 글자 색
  final bool wave; // 종이 아래 물결 + 금빛 선
  final double artTopW; // 위 그림 너비·오른쪽에서 띄움
  final double artTopRight;
  final String? artTop; // 종이 오른쪽 위 그림 파일
  final String? artBottom; // 종이 오른쪽 아래 그림 파일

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
    this.tabStitch = false,
    this.tabShadow = false,
    this.pastelTabs = false,
    this.coverTo,
    this.grain = false,
    this.board,
    this.boardTo,
    this.boardStitch = const Color(0x00000000),
    this.edge1,
    this.edge2,
    this.ribbon = false,
    this.leaf = false,
    this.bandFrom,
    this.bandTo,
    this.headInk,
    this.headSub,
    this.clip = false,
    this.moreTab,
    this.moreTabFg,
    this.dark = false,
    this.onInk = const Color(0xFFFFFFFF),
    this.ribbonColor,
    this.ribbonStar = false,
    this.rings = false,
    this.secChip = false,
    this.secInk,
    this.wave = false,
    this.artTopW = 150,
    this.artTopRight = 0,
    this.artTop,
    this.artBottom,
  });
}

const kSkins = <Skin>[
  // 기본: 깔끔한 흰 종이 + 청회색 탭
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
    tabStitch: true,
    tabShadow: true,
    grain: true,
    board: Color(0xFF6A4330),
    boardTo: Color(0xFF55331F),
    boardStitch: Color(0xCCE9CDA0),
    edge1: Color(0xFFEBDCC2),
    edge2: Color(0xFFD9C6A6),
    ribbon: true,
    leaf: true,
  ),
  // 파란 다이어리 (대표님 11-29 그림 기준): 하늘색 겉장 + 흰 바느질 + 파스텔 탭 + 수채화 그림
  Skin(
    id: 'sky',
    name: '파란 다이어리',
    paid: true,
    ink: Color(0xFF1C2E4A),
    sub: Color(0xFF6C7C93),
    mute: Color(0xFFA5B2C4),
    line: Color(0xFFDCE6F2),
    lineDark: Color(0xFFC9D8EA),
    accent: Color(0xFF2F74D0),
    red: Color(0xFFE5566A),
    paper: Color(0xFFF7FAFE),
    field: Color(0xFFFFFFFF),
    soft: Color(0xFFE3ECF7),
    off: Color(0xFFCFDBEA),
    cover: Color(0xFFA9C6E6),
    coverTo: Color(0xFF8FB3DA),
    tab: Color(0xFFE6EEF3),
    tabFg: Color(0xFF1F3B63),
    tabOn: Color(0xFF2F5F9E),
    tabOnFg: Color(0xFFFFFFFF),
    shadow: Color(0xFF1F3B63),
    paperR: 26,
    tabR: 14,
    tabGap: 4,
    tabShadow: true,
    pastelTabs: true,
    board: Color(0xFFBBD3EC),
    boardTo: Color(0xFFA6C3E3),
    boardStitch: Color(0xE6FFFFFF),
    edge1: Color(0xFFE9F0F8),
    edge2: Color(0xFFD6E2F0),
    artTop: 'assets/skin/sky_top.png',
    artBottom: 'assets/skin/sky_bottom.png',
  ),
  // 초록 다이어리 (대표님 11-29 그림 기준): 연두 겉장 + 흰 바느질 + 금색 집게 + 잎·펼친 책 그림
  Skin(
    id: 'green',
    name: '초록 다이어리',
    paid: true,
    ink: Color(0xFF1D2630),
    sub: Color(0xFF6F7B74),
    mute: Color(0xFFA8B2AB),
    line: Color(0xFFE2E8E0),
    lineDark: Color(0xFFD0DACF),
    accent: Color(0xFF3F7D4E),
    red: Color(0xFFD9534F),
    paper: Color(0xFFFCFBF7),
    field: Color(0xFFFFFFFD),
    soft: Color(0xFFE6EEE4),
    off: Color(0xFFD3DDD2),
    cover: Color(0xFFC3DCC8),
    coverTo: Color(0xFFB2D0B9),
    tab: Color(0xFFEDF4EB),
    tabFg: Color(0xFF2F5D3A),
    tabOn: Color(0xFF5E9468),
    tabOnFg: Color(0xFFFFFFFF),
    shadow: Color(0xFF24462D),
    paperR: 26,
    tabR: 14,
    tabGap: 4,
    tabShadow: true,
    board: Color(0xFF9CC7A6),
    boardTo: Color(0xFF86B893),
    boardStitch: Color(0xE6FFFFFF),
    edge1: Color(0xFFEFEEE8),
    edge2: Color(0xFFDFE3DA),
    clip: true,
    artTopW: 112,
    artTop: 'assets/skin/green_top.png',
    artBottom: 'assets/skin/green_bottom.png',
  ),
  // 밤하늘 (대표님 11-29 그림 기준): 짙은 남색 바깥·탭 + 흰 종이 + 종이 위쪽 밤하늘 띠(달·산)
  Skin(
    id: 'night',
    name: '밤하늘',
    paid: true,
    ink: Color(0xFF16233F),
    sub: Color(0xFF6B7890),
    mute: Color(0xFFA4AEC0),
    line: Color(0xFFE2E7EF),
    lineDark: Color(0xFFCDD6E3),
    accent: Color(0xFF2F74D0),
    red: Color(0xFFE5566A),
    paper: Color(0xFFFFFFFF),
    field: Color(0xFFFFFFFF),
    soft: Color(0xFFE6ECF5),
    off: Color(0xFFD2DAE6),
    cover: Color(0xFF1D3160),
    coverTo: Color(0xFF14244A),
    tab: Color(0xFF233A6E),
    tabFg: Color(0xFFFFFFFF),
    tabOn: Color(0xFF2F74D0),
    tabOnFg: Color(0xFFFFFFFF),
    tabLine: Color(0xFF3B548C),
    shadow: Color(0xFF060D20),
    paperR: 26,
    tabR: 14,
    tabGap: 4,
    tabShadow: true,
    bandFrom: Color(0xFF152654),
    bandTo: Color(0xFF244683),
    headInk: Color(0xFFFFFFFF),
    headSub: Color(0xFFD3DDF0),
    moreTab: Color(0xFF233A6E),
    moreTabFg: Color(0xFFFFFFFF),
  ),
  // 남색 스프링 노트 (대표님 11-29 그림 기준): 남색 가죽 겉장 + 흰 바느질 + 만년필 (스프링 고리는 뺌) + 별 책갈피 + 파스텔 탭
  Skin(
    id: 'note',
    name: '남색 노트',
    paid: true,
    ink: Color(0xFF17233D),
    sub: Color(0xFF6A7488),
    mute: Color(0xFFA3ABBA),
    line: Color(0xFFE1E5EC),
    lineDark: Color(0xFFCDD4DF),
    accent: Color(0xFF2F74D0),
    red: Color(0xFFE5343C),
    paper: Color(0xFFFDFDFE),
    field: Color(0xFFFFFFFF),
    soft: Color(0xFFDCE9FB),
    off: Color(0xFFD2DAE6),
    cover: Color(0xFF2C4066),
    coverTo: Color(0xFF22324F),
    tab: Color(0xFFE3EEFA),
    tabFg: Color(0xFF17233D),
    tabOn: Color(0xFF4C7FD6), // 고른 탭은 겉장(남색)보다 밝게 (대표님 11-29)
    tabOnFg: Color(0xFFFFFFFF),
    shadow: Color(0xFF0B1426),
    paperR: 24,
    tabR: 14,
    tabGap: 4,
    tabShadow: true,
    pastelTabs: true,
    grain: true,
    board: Color(0xFF32486F),
    boardTo: Color(0xFF263A5C),
    boardStitch: Color(0xE6FFFFFF),
    edge1: Color(0xFFEDEFF3),
    edge2: Color(0xFFDADFE7),
    ribbon: true,
    ribbonStar: true,
    secChip: true,
    artTop: 'assets/skin/note_top.png',
    artTopW: 92,
    artTopRight: 34,
  ),
  // 검정·금 (대표님 11-29 그림 기준): 검은 종이 + 흰 글자 + 금색 강조·책갈피 + 아래 금빛 물결
  Skin(
    id: 'noir',
    name: '검정 금빛',
    paid: true,
    ink: Color(0xFFF5F4F1),
    sub: Color(0xFFADADB2),
    mute: Color(0xFF7B7B81),
    line: Color(0xFF2F2F34),
    lineDark: Color(0xFF3D3D43),
    accent: Color(0xFFE2B45C),
    red: Color(0xFFEF6F63),
    paper: Color(0xFF18181B),
    field: Color(0xFF212125),
    soft: Color(0xFF2C2C31),
    off: Color(0xFF3D3D43),
    cover: Color(0xFF121214),
    coverTo: Color(0xFF09090A),
    tab: Color(0xFF1E1E22),
    tabFg: Color(0xFFFFFFFF),
    tabOn: Color(0xFFD7AB52),
    tabOnFg: Color(0xFF1C1508),
    tabLine: Color(0xFF38383E),
    shadow: Color(0xFF000000),
    paperR: 26,
    tabR: 14,
    tabGap: 4,
    tabShadow: true,
    board: Color(0xFF232327),
    boardTo: Color(0xFF151517),
    moreTab: Color(0xFF1E1E22),
    moreTabFg: Color(0xFFFFFFFF),
    dark: true,
    onInk: Color(0xFF18181B),
    ribbon: true,
    ribbonColor: Color(0xFFD7AB52),
    secInk: Color(0xFFE2B45C),
    wave: true,
  ),
];

/// 지금 테마
Skin gSkin = kSkins.first;

Skin skinOf(String id) => kSkins.firstWhere((s) => s.id == id, orElse: () => kSkins.first);
