// 데이콕 — 시작점
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/feature.dart';
import 'core/frame.dart';
import 'core/notes.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'pages/alarm.dart';
import 'pages/cal.dart';
import 'pages/dday.dart';
import 'pages/diary.dart';
import 'pages/home.dart';
import 'pages/keep.dart';
import 'pages/memo.dart';
import 'pages/money.dart';
import 'pages/more.dart';
import 'pages/shop.dart';
import 'pages/skins.dart';
import 'pages/todo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  store.skinOverride = Uri.base.queryParameters['skin'];
  store.langOverride = Uri.base.queryParameters['lang']; // 화면 확인용 ?lang=en
  await store.load();
  store.onChanged = syncNotesSoon; // 자료가 바뀌면 알림 예약을 다시 맞춘다
  syncNotesSoon();
  runApp(const DayApp());
}

class DayApp extends StatelessWidget {
  const DayApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: '${tr(kAppName)} – ${tr(kAppSub)}',
        debugShowCheckedModeBanner: false,
        theme: dayTheme(),
        // 달력·시계 고르는 창도 같은 언어로
        locale: Locale(gLang),
        supportedLocales: [for (final l in kLangs) Locale(l.$1)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // 휴대폰 글자 크기를 아주 크게 해 둔 분도 화면이 깨지지 않게 조금만 따라감
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final base = mq.textScaler.scale(1).clamp(0.9, 1.15);
          // 설정의 글자 크기·검정 바탕 (대표님 11-29)
          return ListenableBuilder(
            listenable: store,
            builder: (c, _) {
              final w = MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(base * kFontBase * store.font)), child: child!);
              return w;
            },
          );
        },
        home: const Shell(),
      ));
}

Widget pageOf(String id) => switch (id) {
      'memo' => const MemoPage(),
      'diary' => const DiaryPage(),
      'shop' => const ShopPage(),
      'money' => const MoneyPage(),
      'todo' => const TodoPage(),
      'cal' => const CalPage(),
      'keep' => const KeepPage(),
      'dday' => const DdayPage(),
      'alarm' => const AlarmPage(),
      _ => const HomePage(),
    };

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  String _cur = 'home';
  String _prev = 'home';
  late final AnimationController _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));

  @override
  void initState() {
    super.initState();
    final q = Uri.base.queryParameters;
    // 화면 확인용: ?all=1 (탭 전부 켬) · ?tab=cal (그 탭부터) · ?flip=1 (넘어가는 중간에서 멈춤)
    if (q['all'] == '1') store.tabs = [for (final f in kFeats) f.id];
    final t = q['tab'];
    if (t != null && store.tabs.contains(t)) _cur = t;
    _prev = _cur;
    final fs = double.tryParse(q['font'] ?? '');
    if (fs != null) store.font = fs;
    if (fs != null) WidgetsBinding.instance.addPostFrameCallback((_) => store.refresh());
    if (q['flip'] == '1') {
      _prev = store.tabs.firstWhere((e) => e != _cur, orElse: () => _cur);
      _ac.value = 0.5;
    } else {
      _ac.value = 1;
    }
    jumpTo = _go;
    final ic = q['icons'];
    if (ic != null) {
      store.icons = [for (final i in ic.split(',')) if (kFeats.any((f) => f.id == i)) i];
      store.tabs = [for (final t in store.tabs) if (!store.icons.contains(t)) t];
    }
    if (q['demo'] != null && store.icons.contains(q['demo'])) WidgetsBinding.instance.addPostFrameCallback((_) => _go(q['demo']!));
    if (q['demo'] == 'skins') WidgetsBinding.instance.addPostFrameCallback((_) => openSkins(context));
    if (q['demo'] == 'draw') {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await newDrawMemo(context);
        _go('memo');
      });
    }
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  void _go(String id) {
    // 홈 아이콘으로 둔 기능: 탭이 아니므로 한 장을 따로 연다
    if (!store.tabs.contains(id) && store.icons.contains(id)) {
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FeatPage(id)));
      return;
    }
    if (id == _cur || !store.tabs.contains(id)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _prev = _cur;
      _cur = id;
    });
    _ac.forward(from: 0);
  }

  // 종이 넘김 (대표님 11-29): 뒤쪽 탭으로 갈 땐 지금 장이 왼쪽 축을 따라 넘어가고, 앞쪽 탭으로 갈 땐 그 장이 다시 덮인다.
  Widget _sheets(List<String> ids) => AnimatedBuilder(
        animation: _ac,
        builder: (ctx, _) {
          final ci = ids.indexOf(_cur);
          final pi = ids.indexOf(_prev);
          final moving = _ac.value < 1 && _prev != _cur && pi >= 0;
          final t = Curves.easeInOut.transform(_ac.value);
          final forward = ci > pi;
          final top = !moving ? _cur : (forward ? _prev : _cur); // 넘어가는 장
          final under = !moving ? '' : (forward ? _cur : _prev); // 아래 깔린 장
          final turn = forward ? t : 1 - t; // 0 = 펴짐, 1 = 다 넘어감
          final order = [for (final i in ids) if (i != top) i, top];
          return Stack(fit: StackFit.expand, children: [
            for (final i in order)
              KeyedSubtree(
                key: ValueKey('sheet_$i'),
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
                                child: PaperBg(child: pageOf(i)),
                              ),
                            )
                          : DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: (moving && i == under) ? 0.10 * (1 - turn) : 0)),
                              child: PaperBg(child: pageOf(i)),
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
          builder: (ctx, _) {
            final ids = List<String>.from(store.tabs);
            if (!ids.contains(_cur)) {
              // 보고 있던 탭을 설정에서 껐을 때
              _cur = 'home';
              _prev = 'home';
            }
            if (!ids.contains(_prev)) _prev = _cur;
            return DayFrame(
              tabs: [for (final i in ids) featOf(i)],
              tab: ids.indexOf(_cur),
              onTab: (i) => _go(ids[i]),
              onMore: () => openMore(context),
              child: _sheets(ids),
            );
          },
        ),
      );
}

/// 홈 아이콘으로 연 기능 한 장 (위에 돌아가기 줄 + 그 기능 화면)
class FeatPage extends StatelessWidget {
  final String id;
  const FeatPage(this.id, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          backgroundColor: kPaper,
          body: SafeArea(
            child: Column(children: [
              SizedBox(
                height: 42,
                child: Row(children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.arrow_back_rounded, size: 21, color: kInk),
                        const SizedBox(width: 6),
                        Text(tr('홈'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: kInk)),
                      ]),
                    ),
                  ),
                ]),
              ),
              Expanded(child: pageOf(id)),
            ]),
          ),
        ),
      );
}
