// 데이콕 — 시작점
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/frame.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'pages/cal.dart';
import 'pages/keep.dart';
import 'pages/memo.dart';
import 'pages/more.dart';
import 'pages/todo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const DayApp());
}

class DayApp extends StatelessWidget {
  const DayApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '$kAppName – $kAppSub',
        debugShowCheckedModeBanner: false,
        theme: dayTheme(),
        locale: const Locale('ko', 'KR'),
        supportedLocales: const [Locale('ko', 'KR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // 휴대폰 글자 크기를 아주 크게 해 둔 분도 화면이 깨지지 않게 조금만 따라감
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final s = mq.textScaler.scale(1).clamp(0.9, 1.15);
          return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(s)), child: child!);
        },
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0; // 메모가 먼저, 달력은 뒤 (대표님 11-29)

  @override
  void initState() {
    super.initState();
    // 주소 뒤 ?tab=2 처럼 열면 그 탭부터 (화면 확인용)
    final t = int.tryParse(Uri.base.queryParameters['tab'] ?? '');
    if (t != null && t >= 0 && t < kTabs.length) _tab = t;
    if (Uri.base.queryParameters['sky'] == '1') store.sky = true;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kCover,
        body: ListenableBuilder(
          listenable: store,
          builder: (ctx, child) => DayFrame(
          sky: store.sky,
          tab: _tab,
          onTab: (i) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _tab = i);
          },
          onMore: () => openMore(context),
          child: child!,
          ),
          child: IndexedStack(index: _tab, children: const [MemoPage(), TodoPage(), CalPage(), KeepPage()]),
        ),
      );
}
