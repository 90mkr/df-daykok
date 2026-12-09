// 종이 안 꾸미기 (대표님 12-09) — 바깥 틀은 깔끔하게, 종이 안(메모·일기 내용)은 자기 감성대로.
// 1단계: 쪽지(한 편) 단위로 글꼴·글자색을 고른다. 글자마다 다르게 칠하는 것은 나중(저장 형식이 바뀜).
// 저장: Memo·Diary 의 font(글꼴 id, '' = 기본) · ink(색 번호, 0 = 기본). 백업 파일에 그대로 들어간다.
import 'package:flutter/material.dart';

import 'l10n.dart';
import 'theme.dart';

/// 글꼴: id · 이름 · 글꼴 가족 · 크기 배율(같은 pt 라도 손글씨 글꼴은 작아 보여 키움)
/// 글꼴 파일은 자주 쓰는 한글 2,350자 + 영문·기호만 담아 줄였다(앱 용량). 없는 글자는 기본 글꼴로 나온다.
const kPens = <(String, String, String?, double)>[
  ('', '기본', null, 1.0),
  ('pen', '손글씨', 'NanumPen', 1.38),
  ('gaegu', '동글동글', 'Gaegu', 1.14),
  ('jua', '또박또박', 'Jua', 1.0),
  ('yeon', '붓글씨', 'YeonSung', 1.08),
];

/// 글자색: 0 = 기본(놓인 곳의 글자색). 종이가 밝은 테마만 있으므로 짙은 색으로만 고른다.
const kInks = <Color?>[
  null,
  Color(0xFF2B3A67), // 남색
  Color(0xFF2F6FD6), // 파랑
  Color(0xFF2F8A5F), // 초록
  Color(0xFF7A4FBF), // 보라
  Color(0xFFD1457A), // 분홍
  Color(0xFFDB6F2A), // 주황
  Color(0xFF8B5A3C), // 갈색
];

(String, String, String?, double) _pen(String id) => kPens.firstWhere((p) => p.$1 == id, orElse: () => kPens.first);

/// 기본 글자 모양에 그 쪽지의 글꼴·색을 입힌다
TextStyle decoStyle(TextStyle base, String font, int ink) {
  final p = _pen(font);
  final c = (ink > 0 && ink < kInks.length) ? kInks[ink] : null;
  if (p.$3 == null && c == null) return base;
  return base.copyWith(
    fontFamily: p.$3,
    fontSize: base.fontSize == null ? null : base.fontSize! * p.$4,
    // 손글씨 글꼴은 굵기가 하나뿐이라 굵게 하면 뭉개진다
    fontWeight: p.$3 == null ? base.fontWeight : FontWeight.w400,
    letterSpacing: p.$3 == null ? base.letterSpacing : 0,
    height: p.$3 == null ? base.height : (base.height ?? 1.4) * 0.96,
    color: c ?? base.color,
  );
}

/// 적는 창 안의 꾸미기 줄: 글꼴(그 글꼴로 쓴 「가나다」) + 색 점
class DecoBar extends StatelessWidget {
  final String font;
  final int ink;
  final void Function(String font, int ink) onChange;
  const DecoBar({super.key, required this.font, required this.ink, required this.onChange});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final p in kPens)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => onChange(p.$1, ink),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(10), border: Border.all(color: font == p.$1 ? kBlue : kLineDark, width: 1)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(tr('가나다'), textScaler: TextScaler.noScaling, style: TextStyle(fontFamily: p.$3, fontSize: 15 * p.$4, height: 1.05, color: font == p.$1 ? kBlue : kInk)),
                      Text(tr(p.$2), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 9.5, height: 1.2, color: font == p.$1 ? kBlue : kMute)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Row(children: [
          for (var i = 0; i < kInks.length; i++)
            GestureDetector(
              onTap: () => onChange(font, i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(right: 9),
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  // 고른 색은 바깥에 가는 고리 (테두리는 1px)
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ink == i ? kInk : Colors.transparent, width: 1)),
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: kInks[i] ?? kField, border: kInks[i] == null ? Border.all(color: kLineDark, width: 1) : null),
                    child: kInks[i] == null ? Text('A', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kInk)) : null,
                  ),
                ),
              ),
            ),
        ]),
      ]);
}
