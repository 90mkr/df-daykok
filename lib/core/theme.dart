// 아임노트 디자인 규칙 (대표님 11-29)
// ─ 실사 다이어리(종이 질감)가 아니라 「깔끔한 디지털 화면 + 오른쪽 색인 탭」. 장식으로 자리를 쓰지 않는다.
// ─ 색: 흰 종이 + 짙은 남색 글자(kInk) + 파랑(kBlue)은 꼭 짚을 곳에만. 색인 탭만 파스텔.
// ─ 글꼴: Pretendard. 제목은 굵은 말 + 가는 말을 섞고, 크기 차이를 크게 둔다.
// ─ 선은 1px 까지만. 그림자는 옅고 고르게(아래로 처지지 않게).
import 'package:flutter/material.dart';

import 'skin.dart';

export 'skin.dart';

const kAppName = '아임노트';
const kAppSub = '메모·일정·입출금·명함'; // 다이어리 모양을 했을 뿐 다이어리 앱이 아니다 — 내 일과 생활에 필요한 것을 모아 두는 앱 (대표님 11-29)
const kVersion = '0.1.0';

/// 기본 글자 배율. 설정의 글자 크기는 여기에 더 곱한다.
/// 처음엔 1.4(대표님 11-29: 훨씬 크게)였다가, 너무 커서 그때의 80%(1.12)를 기본으로 낮춤(대표님 11-30).
const kFontBase = 1.12;

// 색은 테마(skin.dart)에서 온다. 화면 코드는 이 이름만 쓴다.
Color get kTab => gSkin.tab;
Color get kInk => gSkin.ink; // 글자·단추
Color get kBlue => gSkin.accent; // 짚을 곳
Color get kRed => gSkin.red;
Color get kSub => gSkin.sub;
Color get kMute => gSkin.mute;
Color get kLine => gSkin.line;
Color get kLineDark => gSkin.lineDark;
Color get kCover => gSkin.cover; // 종이 바깥
Color get kPaper => gSkin.paper; // 종이
Color get kField => gSkin.field; // 적는 칸·단추 바탕
Color get kSoft => gSkin.soft; // 옅은 채움
Color get kOff => gSkin.off; // 꺼진 스위치
Color get kOnInk => gSkin.onInk; // 짙은 단추(kInk 바탕) 위의 글자
Color get kSecInk => gSkin.secInk ?? gSkin.ink; // 묶음 제목 글자

/// 필기 펜 기본 색 (필기 종이는 어느 테마에서나 흰색)
const kPenInk = Color(0xFF1B2437);
const kPad = 24.0; // 종이 안 왼쪽 여백
const kPadR = 20.0;

List<BoxShadow> get kShadow => [BoxShadow(color: gSkin.shadow.withValues(alpha: 0.07), blurRadius: 14, offset: Offset.zero)];

ThemeData dayTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Pretendard',
    colorScheme: ColorScheme.fromSeed(seedColor: gSkin.dark ? gSkin.accent : kInk, brightness: gSkin.dark ? Brightness.dark : Brightness.light, primary: kInk, onPrimary: kOnInk, surface: kPaper, onSurface: kInk),
    scaffoldBackgroundColor: kCover,
    splashFactory: NoSplash.splashFactory,
    highlightColor: kInk.withValues(alpha: 0.04),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: kInk, displayColor: kInk),
    textSelectionTheme: TextSelectionThemeData(cursorColor: kBlue, selectionColor: kBlue.withValues(alpha: 0.18), selectionHandleColor: kBlue),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: kPaper,
      surfaceTintColor: kPaper,
      headerBackgroundColor: kPaper,
      headerForegroundColor: kInk,
      dividerColor: kLine,
    ),
    timePickerTheme: TimePickerThemeData(backgroundColor: kPaper),
    dialogTheme: DialogThemeData(backgroundColor: kPaper, surfaceTintColor: kPaper),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: kPaper, surfaceTintColor: kPaper),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: kInk),
  );
}

/// 종이 위쪽 짙은 띠가 있는 테마에서, 그 띠 위에 놓이는 제목 글자인지 알려 주는 표시 (frame.dart 의 PaperBg 가 깐다)
class OnBand extends InheritedWidget {
  const OnBand({super.key, required super.child});
  static bool of(BuildContext c) => c.getInheritedWidgetOfExactType<OnBand>() != null;
  @override
  bool updateShouldNotify(OnBand oldWidget) => false;
}

/// 화면 맨 위 제목 글자 색 (띠가 있는 테마에서는 밝은 색)
Color headInk(BuildContext c) => (gSkin.headInk != null && OnBand.of(c)) ? gSkin.headInk! : kInk;
Color headSub(BuildContext c) => (gSkin.headSub != null && OnBand.of(c)) ? gSkin.headSub! : kSub;

/// 띠 높이 (글자가 놓이는 짙은 부분). 그 아래로 조금 더 번지며 사라진다.
const kBandH = 90.0;
