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

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int _tab = 0; // 메모가 먼저, 달력은 뒤 (대표님 11-29)
  int _prev = 0;
  late final AnimationController _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));
  static const _pages = <Widget>[MemoPage(), TodoPage(), CalPage(), KeepPage()];

  @override
  void initState() {
    super.initState();
    // 주소 뒤 ?tab=2 처럼 열면 그 탭부터 (화면 확인용)
    final q = Uri.base.queryParameters;
    final t = int.tryParse(q['tab'] ?? '');
    if (t != null && t >= 0 && t < kTabs.length) _tab = t;
    _prev = _tab;
    if (q['sky'] == '1') store.sky = true;
    // ?flip=1 : 넘어가는 중간 모습에서 멈춤 (화면 확인용)
    if (q['flip'] == '1') {
      _prev = _tab == 0 ? 1 : 0;
      _ac.value = 0.5;
    } else {
      _ac.value = 1;
    }
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _prev = _tab;
      _tab = i;
    });
    _ac.forward(from: 0);
  }

  // 종이 넘김 (대표님 11-29): 뒤쪽 탭으로 갈 땐 지금 장이 왼쪽 축을 따라 넘어가고, 앞쪽 탭으로 갈 땐 그 장이 다시 덮인다.
  Widget _sheets() => AnimatedBuilder(
        animation: _ac,
        builder: (ctx, _) {
          final moving = _ac.value < 1 && _prev != _tab;
          final t = Curves.easeInOut.transform(_ac.value);
          final forward = _tab > _prev;
          final top = !moving ? _tab : (forward ? _prev : _tab); // 넘어가는 장
          final under = !moving ? -1 : (forward ? _tab : _prev); // 아래 깔린 장
          final turn = forward ? t : 1 - t; // 0 = 펴짐, 1 = 다 넘어감
          final order = [for (var i = 0; i < _pages.length; i++) if (i != top) i, top];
          return Stack(fit: StackFit.expand, children: [
            for (final i in order)
              KeyedSubtree(
                key: ValueKey('sheet$i'),
                child: Offstage(
                  offstage: i != top && i != under,
                  child: TickerMode(
                    enabled: i == top || i == under,
                    child: IgnorePointer(
                      ignoring: moving,
                      child: (moving && i == top)
                          ? Transform(
                              alignment: Alignment.centerLeft,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0005)
                                ..rotateY(turn * 1.5708),
                              child: DecoratedBox(
                                position: DecorationPosition.foreground,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.02 * turn), Colors.black.withValues(alpha: 0.22 * turn)]),
                                ),
                                child: PaperBg(sky: store.sky, child: _pages[i]),
                              ),
                            )
                          : DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: (moving && i == under) ? 0.10 * (1 - turn) : 0)),
                              child: PaperBg(sky: store.sky, child: _pages[i]),
                            ),
                    ),
                  ),
                ),
              ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kCover,
        body: ListenableBuilder(
          listenable: store,
          builder: (ctx, _) => DayFrame(tab: _tab, onTab: _go, onMore: () => openMore(context), child: _sheets()),
        ),
      );
}
