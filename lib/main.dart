// 데이콕 — 시작점
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/backup.dart';
import 'core/feature.dart';
import 'core/frame.dart';
import 'core/notes.dart';
import 'core/speak.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'core/ui.dart';
import 'core/weather.dart';
import 'pages/alarm.dart';
import 'pages/cal.dart';
import 'pages/card.dart';
import 'pages/care.dart';
import 'pages/dday.dart';
import 'pages/diary.dart';
import 'pages/draw.dart';
import 'pages/note.dart';
import 'pages/home.dart';
import 'pages/intro.dart';
import 'pages/keep.dart';
import 'pages/link.dart';
import 'pages/lock.dart';
import 'pages/memo.dart';
import 'pages/money.dart';
import 'pages/months.dart';
import 'pages/more.dart';
import 'pages/shop.dart';
import 'pages/skins.dart';
import 'pages/split.dart';
import 'pages/todo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 크롬(웹)에서 글을 길게 눌러 고르면 「복사·붙여넣기」 단추가 안 떴음 (대표님 12-03) — 브라우저 메뉴 대신 앱의 메뉴를 쓴다
  if (kIsWeb) BrowserContextMenu.disableContextMenu();
  store.skinOverride = Uri.base.queryParameters['skin'];
  wxRegionOverride = Uri.base.queryParameters['region']; // 화면 확인용 ?region=US
  store.langOverride = Uri.base.queryParameters['lang']; // 화면 확인용 ?lang=en
  await store.load();
  // 자료가 바뀌면 알림 예약과 읽어 줄 때를 다시 맞춘다
  store.onChanged = () {
    syncNotesSoon();
    Speak.arm();
  };
  syncNotesSoon();
  Speak.arm();
  // 매주 자동 파일 백업 (화면을 늦추지 않게 조금 뒤에)
  Future.delayed(const Duration(seconds: 6), autoFileBackup);
  WidgetsBinding.instance.addObserver(_LockWatch()); // 앱을 내려놓으면 다시 잠근다
  runApp(const DayApp());
}

final _introGone = ValueNotifier<bool>(introDone);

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
              // 읽어 주는 중에 화면을 누르면 바로 멈춘다
              final w = Listener(onPointerDown: (_) => Speak.stop(), behavior: HitTestBehavior.translucent, child: MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(base * kFontBase * store.font)), child: child!));
              // 앱 전체 잠금: 무엇이 열려 있든 그 위를 덮는다
              final body = store.appLocked ? Stack(children: [w, const Positioned.fill(child: AppLock())]) : w;
              // 첫 화면(인트로): 앱을 켤 때 한 번 (대표님 12-02)
              return ValueListenableBuilder<bool>(
                valueListenable: _introGone,
                builder: (_, gone, __) => AnnotatedRegion<SystemUiOverlayStyle>(
                  // 휴대폰 맨 위 상태 줄·맨 아래 단추 줄 색을 테마 바깥 색에 맞춤 (대표님 12-02: 아래가 파랑으로 고정돼 보였음)
                  value: _bars(gone ? gSkin.cover : kIntroTop, gone ? (gSkin.coverTo ?? gSkin.cover) : kIntroBottom),
                  child: gone ? body : Stack(children: [body, Positioned.fill(child: IntroOverlay(onDone: () => _introGone.value = true))]),
                ),
              );
            },
          );
        },
        home: const Shell(),
      ));
}

SystemUiOverlayStyle _bars(Color top, Color bottom) {
  Brightness icons(Color c) => c.computeLuminance() > 0.5 ? Brightness.dark : Brightness.light;
  return SystemUiOverlayStyle(
    statusBarColor: top,
    statusBarIconBrightness: icons(top),
    statusBarBrightness: icons(top) == Brightness.dark ? Brightness.light : Brightness.dark,
    systemNavigationBarColor: bottom,
    systemNavigationBarDividerColor: bottom,
    systemNavigationBarIconBrightness: icons(bottom),
  );
}

/// 기능 화면 (잠긴 기능이면 비밀번호부터)
Widget pageOf(String id) => id == 'home' ? const HomePage() : LockGate(id: id, child: _page(id));

Widget _page(String id) => switch (id) {
      'memo' => const MemoPage(),
      'diary' => const DiaryPage(),
      'shop' => const ShopPage(),
      'money' => const MoneyPage(),
      'card' => const CardPage(),
      'care' => const CarePage(),
      'todo' => const TodoPage(),
      'cal' => const CalPage(),
      'keep' => const KeepPage(),
      'link' => const LinkPage(),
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
    // 화면 확인용 가계부 예시: ?demo=budget(예산·고정 지출·지난달 자료) · moneyset · fixed · moneyedit(창 열기)
    if (const ['budget', 'moneyset', 'fixed', 'moneyedit'].contains(q['demo'])) {
      final n = DateTime.now();
      final k = '${n.year}-${two(n.month)}';
      final p = DateTime(n.year, n.month - 1);
      final pk = '${p.year}-${two(p.month)}';
      store.budget = 1200000;
      store.moneys.addAll([
        Money(id: 'd1', day: '$k-03', amount: 620000, income: false, cat: '생활', memo: '월세', at: 1, pay: '계좌', fx: 'f1'),
        Money(id: 'd2', day: '$k-12', amount: 84000, income: false, cat: '장보기', memo: '마트', at: 2, pay: '카드'),
        Money(id: 'd3', day: '$k-20', amount: 46000, income: false, cat: '식비', memo: '저녁 모임', at: 3, pay: '카드'),
        Money(id: 'd4', day: '$k-25', amount: 2800000, income: true, cat: '월급', memo: '', at: 4),
        Money(id: 'd5', day: ymd(n), amount: 8000, income: false, cat: '식비', memo: '점심', at: 5, pay: '현금'),
        Money(id: 'd6', day: '$pk-10', amount: 700000, income: false, cat: '생활', memo: '월세', at: 6),
      ]);
      store.fixeds.addAll([Fixed(id: 'f1', memo: '월세', amount: 620000, cat: '생활', pay: '계좌', day: 3), Fixed(id: 'f2', memo: '통신비', amount: 55000, cat: '생활', pay: '카드', day: 28)]);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (q['demo'] == 'moneyset') openMoneySet(context);
        if (q['demo'] == 'fixed') openSheet(context, const FixedListSheet());
        if (q['demo'] == 'moneyedit') openSheet(context, MoneySheet(store.moneys.firstWhere((m) => m.id == 'd2')));
      });
    }
    // 화면 확인용: ?draw=demo(예시 획) · pen(펜 설정) · erase(지우개) · paper(종이 창) — 노트 쓰기 화면을 바로 엶
    if (q['note'] != null) WidgetsBinding.instance.addPostFrameCallback((_) => openNoteDemo(context, q['note']!));
    if (q['draw'] != null) WidgetsBinding.instance.addPostFrameCallback((_) => openDraw(context, demo: q['draw']));
    // 화면 확인용: ?pin=1234&lock=all 또는 lock=diary,money
    if (q['pin'] != null) {
      store.setPin(q['pin']!);
      if (q['lock'] == 'all') {
        store.setLockAll(true);
      } else {
        for (final i in (q['lock'] ?? '').split(',')) {
          if (i.isNotEmpty) store.lockIds.add(i);
        }
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => store.relock());
    }
    // 화면 확인용: ?cur=USD (통화) · ?demo=card (명함 예시)
    if (q['cur'] != null) {
      store.curCode = q['cur']!;
      gCur = curOf(store.curCode);
    }
    if (q['demo'] == 'card' || q['card'] != null) {
      store.card = MyCard(name: '홍길동', title: '대표', company: '모아상사', phone: '01012345678', email: 'hello@example.com', addr: '서울 중구 세종대로 1', links: ['https://example.com', 'https://instagram.com/example'], look: int.tryParse(q['card'] ?? '') ?? 0);
      if (q['logo'] == '1') {
        demoLogo().then((id) {
          if (id != null) {
            store.card.logo = id;
            store.changed();
          }
        });
      }
    }
    // 화면 확인용: ?demo=care (나의 관리 예시 — 몸무게 2주 치·식단·운동·레시피)
    if (q['demo'] == 'care') {
      final n = dayOnly(DateTime.now());
      store.careGoal = 650;
      for (var i = 13; i >= 0; i--) {
        final d = ymd(n.subtract(Duration(days: i)));
        final c = store.careOf(d);
        if (i != 4 && i != 9) c.w = 702 - (13 - i) * 2 + (i % 3 == 0 ? 3 : 0);
        if (i >= 1 && i % 2 == 0) c.ex.add(CareEx(id: 'e$i', name: '걷기', min: 40));
        if (i >= 1 && i <= 3) c.ex.add(CareEx(id: 'x$i', name: '스쿼트', min: 15));
      }
      final t = store.careOf(ymd(n));
      t.b = '그릭요거트, 블루베리';
      t.l = '현미밥 반 공기, 닭가슴살 샐러드';
      t.ex.add(CareEx(id: 'e0', name: '걷기', min: 45));
      store.recipes.addAll([
        Recipe(id: 'r1', title: '두부 달걀 볶음', body: '두부 반 모, 달걀 2개, 대파\n두부를 으깨 달걀과 볶고 소금 조금', at: 1),
        Recipe(id: 'r2', title: '닭가슴살 양배추 쌈', body: '닭가슴살 100g, 양배추, 쌈장 조금', at: 2),
      ]);
    }
    if (q['voice'] == '1') store.setVoice(on: true, brief: true);
    if (q['demo'] == 'voice') WidgetsBinding.instance.addPostFrameCallback((_) => openSheet(context, SheetBody(title: tr('음성 안내'), children: const [VoiceSettings()])));
    if (q['demo'] == 'split') WidgetsBinding.instance.addPostFrameCallback((_) => openSheet(context, const SplitSheet(text: '12월.일정표에 넣으시요.\n15일.아침.7시반에 출발.\nㅡ1시도착(일광신도시)\n유치원샘들만남.\n16일.이성자.나부경.선유림\n만남.(차검사감)\n17일.연수네부부.점심.\n18일.회장님.박부위원장님.\n미희언니.오빠만나.\n진하해수욕장.횟집\n저녁\n밤늦게ㅡ올라옴.')));
    if (q['demo'] == 'split0') WidgetsBinding.instance.addPostFrameCallback((_) => openSheet(context, const SplitSheet()));
    if (q['demo'] == 'more') WidgetsBinding.instance.addPostFrameCallback((_) => openMore(context));
    if (q['demo'] == 'months') WidgetsBinding.instance.addPostFrameCallback((_) => openMonths(context));
    if (q['demo'] == 'notes') WidgetsBinding.instance.addPostFrameCallback((_) => openSheet(context, SheetBody(title: tr('알림'), children: const [NoteSettings()])));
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
                                child: PaperBg(home: i == 'home', child: pageOf(i)),
                              ),
                            )
                          : DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: (moving && i == under) ? 0.10 * (1 - turn) : 0)),
                              child: PaperBg(home: i == 'home', child: pageOf(i)),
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

class _LockWatch with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) store.relock();
    if (state == AppLifecycleState.resumed) Speak.arm();
  }
}
