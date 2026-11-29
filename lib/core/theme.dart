// 데이콕 디자인 규칙 (대표님 11-29)
// ─ 실사 다이어리(종이 질감)가 아니라 「깔끔한 디지털 화면 + 오른쪽 색인 탭」. 장식으로 자리를 쓰지 않는다.
// ─ 색: 흰 종이 + 짙은 남색 글자(kInk) + 파랑(kBlue)은 꼭 짚을 곳에만. 색인 탭만 파스텔.
// ─ 글꼴: Pretendard. 제목은 굵은 말 + 가는 말을 섞고, 크기 차이를 크게 둔다.
// ─ 선은 1px 까지만. 그림자는 옅고 고르게(아래로 처지지 않게).
import 'package:flutter/material.dart';

const kAppName = '데이콕';
const kAppSub = '메모·일정 다이어리';
const kVersion = '0.1.0';

/// 기본 글자 배율 (대표님 11-29: 지금보다 훨씬 크게). 설정의 글자 크기는 여기에 더 곱한다.
const kFontBase = 1.4;

/// 색인 탭 색: 모두 같은 회색(청회색), 고른 탭만 짙은 남색 (대표님 11-29: 탭마다 색이 다르면 어지럽고 약함)
const kTab = Color(0xFF5E7B80);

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

/// 검정 바탕용 색 바꿈 (밝기만 뒤집고 색조는 그대로). 두 번 씌우면 원래 색으로 돌아온다.
const kDarkFilter = ColorFilter.matrix(<double>[
  0.5748, -1.4304, -0.1444, 0, 255,
  -0.4252, -0.4304, -0.1444, 0, 255,
  -0.4252, -1.4304, 0.8556, 0, 255,
  0, 0, 0, 1, 0,
]);

final kShadow = [BoxShadow(color: const Color(0xFF1B2437).withValues(alpha: 0.07), blurRadius: 14, offset: Offset.zero)];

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
