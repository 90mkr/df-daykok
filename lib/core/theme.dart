// 데이콕 디자인 규칙 (대표님 11-29)
// ─ 실사 다이어리(종이 질감)가 아니라 「깔끔한 디지털 화면 + 오른쪽 색인 탭」. 장식으로 자리를 쓰지 않는다.
// ─ 색: 흰 종이 + 짙은 남색 글자(kInk) + 파랑(kBlue)은 꼭 짚을 곳에만. 색인 탭만 파스텔.
// ─ 글꼴: Pretendard. 제목은 굵은 말 + 가는 말을 섞고, 크기 차이를 크게 둔다.
// ─ 선은 1px 까지만. 그림자는 옅고 고르게(아래로 처지지 않게).
import 'package:flutter/material.dart';

const kAppName = '데이콕';
const kAppSub = '메모·일정 다이어리';
const kVersion = '0.1.0';

const kInk = Color(0xFF1B2437); // 글자·단추
const kBlue = Color(0xFF2456E6); // 짚을 곳
const kRed = Color(0xFFE5484D);
const kSub = Color(0xFF6B7385);
const kMute = Color(0xFFA3A9B6);
const kLine = Color(0xFFE6E8EC);
const kLineDark = Color(0xFFD5D9E0);
const kCover = Color(0xFFF0F1F3); // 종이 바깥
const kPad = 24.0; // 종이 안 왼쪽 여백
const kPadR = 20.0;

final kShadow = [BoxShadow(color: const Color(0xFF1B2437).withValues(alpha: 0.07), blurRadius: 14, offset: Offset.zero)];

// 색인 탭: 이름 · 아이콘 · 색
const kTabs = <(String, IconData, Color)>[
  ('메모', Icons.edit_outlined, Color(0xFFFFE7A0)),
  ('할 일', Icons.check_box_outlined, Color(0xFFFFD2D6)),
  ('일정', Icons.calendar_today_outlined, Color(0xFFCDE7F4)),
  ('보관', Icons.folder_outlined, Color(0xFFE4D4F4)),
];

ThemeData dayTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Pretendard',
    colorScheme: ColorScheme.fromSeed(seedColor: kInk, primary: kInk, surface: Colors.white),
    scaffoldBackgroundColor: kCover,
    splashFactory: NoSplash.splashFactory,
    highlightColor: kInk.withValues(alpha: 0.04),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: kInk, displayColor: kInk),
    textSelectionTheme: TextSelectionThemeData(cursorColor: kBlue, selectionColor: kBlue.withValues(alpha: 0.18), selectionHandleColor: kBlue),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      headerBackgroundColor: Colors.white,
      headerForegroundColor: kInk,
      dividerColor: kLine,
    ),
    timePickerTheme: const TimePickerThemeData(backgroundColor: Colors.white),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.white),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.white),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: kInk),
  );
}
