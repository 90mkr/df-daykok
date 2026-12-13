import 'dart:typed_data';
import 'dart:math' as math;
// 데이콕 — 시작점
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/backup.dart';
import 'core/feature.dart';
import 'core/frame.dart';
import 'core/att.dart';
import 'core/blob.dart';
import 'core/icons.dart';
import 'core/notes.dart';
import 'core/speak.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'core/ui.dart';
import 'core/weather.dart';
import 'pages/alarm.dart';
import 'pages/backup.dart';
import 'pages/cal.dart';
import 'pages/card.dart';
import 'pages/care.dart';
import 'pages/dday.dart';
import 'pages/diary.dart';
import 'pages/draw.dart';
import 'pages/note.dart';
import 'pages/trash.dart';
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
  String _cur = store.tabs.isNotEmpty ? store.tabs.first : 'home';
  late final AnimationController _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 460));

  @override
  void initState() {
    super.initState();
    final q = Uri.base.queryParameters;
    // 화면 확인용: ?all=1 (탭 전부 켬) · ?tab=cal (그 탭부터) · ?flip=1 (넘어가는 중간에서 멈춤)
    if (q['all'] == '1') {
      // 화면 확인용: 모든 기능 켬 (아래 막대는 기본 세 칸, 나머지는 메뉴)
      store.tabs = List.of(Store.defaultTabs);
      store.icons = [for (final f in kFeats) if (f.id != 'home' && !store.tabs.contains(f.id)) f.id];
    }
    final t = q['tab'];
    if (t != null && store.uses(t)) _cur = t;
    final fs = double.tryParse(q['font'] ?? '');
    if (fs != null) store.font = fs;
    if (fs != null) WidgetsBinding.instance.addPostFrameCallback((_) => store.refresh());
    _ac.value = 1;
    jumpTo = _go;
    final ic = q['icons'];
    if (ic != null) {
      store.icons = [for (final i in ic.split(',')) if (kFeats.any((f) => f.id == i)) i];
      store.tabs = [for (final t in store.tabs) if (!store.icons.contains(t)) t];
    }
    // 화면 확인용: ?bar=memo,cal,... (아래 막대 칸 정하기)
    if (q['bar'] != null) {
      store.tabs = [for (final i in q['bar']!.split(',')) if (kFeats.any((f) => f.id == i) && i != 'home') i].take(Store.maxTabs).toList();
      store.icons = [for (final i in store.icons) if (!store.tabs.contains(i)) i];
    }
    // 확인용: 큰 사진(6MB) 저장·읽기 시험 결과를 메모로 남김
    if (q['blobtest'] == '1') {
      Future(() async {
        final big = Uint8List(6 * 1024 * 1024);
        for (var i = 0; i < big.length; i += 997) {
          big[i] = i % 251;
        }
        final ids = <String>[];
        for (var k = 0; k < 3; k++) {
          final id = await putAtt(big, 'p');
          if (id != null) ids.add(id);
        }
        final back = ids.isEmpty ? null : await loadBlob(ids.last);
        store.addMemo('저장 시험: ${ids.length}/3 저장 · 읽기 ${back?.length == big.length ? '성공' : '실패'}');
        for (final id in ids) {
          await deleteBlob(id);
        }
      });
    }
    if (q['menu'] == '1') WidgetsBinding.instance.addPostFrameCallback((_) => _scaf.currentState?.openEndDrawer());
    // 확인용: 메모 둘·할 일 하나를 지워 휴지통을 열어 봄
    if (q['trash'] == '1') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final m in store.memos.where((m) => !m.pin).take(2).toList()) {
          store.removeMemo(m);
        }
        if (store.todos.isNotEmpty) store.removeTodo(store.todos.first);
        if (mounted) openTrash(context);
      });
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
    // 화면 확인용: ?demo=memos (길이가 다른 메모 여러 장 — 두 줄 쪽지 배치 보기)
    if (q['demo'] == 'memos') {
      final t = DateTime.now().millisecondsSinceEpoch;
      store.memos.addAll([
        Memo(id: 'm1', text: '우유, 달걀, 식빵', at: t - 1000, name: '장 볼 것'),
        Memo(id: 'm2', text: '☐ 견적서 보내기\n☐ 세금계산서 발행\n☑ 회의 자료 정리\n☐ 사진 고르기', at: t - 2000, name: '오늘 할 일'),
        Memo(id: 'm3', text: '와이파이 비밀번호 maple2026!', at: t - 3000),
        Memo(id: 'm4', text: '다음 주에 부모님 댁 가기 전에 선물 챙기기. 아버지는 등산화, 어머니는 스카프가 좋겠다고 하셨음. 백화점은 토요일 오전이 한가함.', at: t - 4000, name: '선물 생각'),
        Memo(id: 'm5', text: '책 제목: 작은 것들의 신', at: t - 90000000),
        Memo(id: 'm6', text: '주차 B2 – 34번 기둥', at: t - 95000000, pin: true),
      ]);
    }
    // 화면 확인용: ?demo=tododay (할 일 날짜 묻기 창) · todos (날짜 있는 할 일 예시)
    if (q['demo'] == 'todos' || q['demo'] == 'tododay') {
      final n = DateTime.now();
      store.todos.addAll([
        Todo(id: 't1', text: '견적서 보내기', at: 1, day: ymd(n)),
        Todo(id: 't2', text: '세금계산서 발행', at: 2, day: ymd(n.add(const Duration(days: 1)))),
        Todo(id: 't3', text: '사진 고르기', at: 3, day: ymd(n.add(const Duration(days: 5)))),
        Todo(id: 't4', text: '회의 자료 정리', at: 4, day: ymd(n.subtract(const Duration(days: 1)))),
        Todo(id: 't5', text: '책장 정리', at: 5),
      ]);
      if (q['demo'] == 'tododay') WidgetsBinding.instance.addPostFrameCallback((_) => openSheet(context, TodoSheet(store.todos.firstWhere((t) => t.id == 't2'))));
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

  final _scaf = GlobalKey<ScaffoldState>();
  final _seen = <String>{}; // 한 번 연 장은 살려 둠 (적던 글·스크롤이 그대로)

  void _go(String id) {
    if (!store.uses(id)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_scaf.currentState?.isEndDrawerOpen ?? false) Navigator.of(context).pop();
    if (id == _cur) return;
    setState(() => _cur = id);
    _ac.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          if (!store.uses(_cur)) _cur = store.tabs.isNotEmpty ? store.tabs.first : 'home';
          _seen.add(_cur);
          _seen.removeWhere((i) => !store.uses(i));
          return Scaffold(
            key: _scaf,
            backgroundColor: kPaper,
            // 대표님 12-13 밤: 메뉴(≡)는 모바일 홈페이지처럼 오른쪽 위 — 메뉴도 오른쪽에서 열림
            endDrawer: _Menu(cur: _cur, onGo: _go),
            drawerEdgeDragWidth: 24,
            body: SafeArea(
              bottom: false,
              child: Column(children: [
                SizedBox(
                  height: 50,
                  child: Row(children: [
                    const Spacer(),
                    IconButton(
                      onPressed: () => _scaf.currentState?.openEndDrawer(),
                      icon: Icon(Icons.menu_rounded, size: 38, color: kInk),
                      tooltip: tr('메뉴'),
                    ),
                    const SizedBox(width: 6),
                  ]),
                ),
                Expanded(child: Stack(fit: StackFit.expand, children: [
                for (final i in _seen)
                  KeyedSubtree(
                    key: ValueKey('sheet_$i'),
                    child: Offstage(
                      offstage: i != _cur,
                      child: TickerMode(
                        enabled: i == _cur,
                        child: i == _cur
                            ? FadeTransition(opacity: CurvedAnimation(parent: _ac, curve: Curves.easeOut), child: PaperBg(home: i == 'home', child: pageOf(i)))
                            : PaperBg(home: i == 'home', child: pageOf(i)),
                      ),
                    ),
                  ),
              ])),
              ]),
            ),
            bottomNavigationBar: _Bar(cur: _cur, onGo: _go),
          );
        },
      );
}

/// 아래 막대 (대표님 12-13): 고른 기능 네 개까지 + 맨 끝 「메뉴」
class _Bar extends StatelessWidget {
  final String cur;
  final ValueChanged<String> onGo;
  const _Bar({required this.cur, required this.onGo});

  @override
  Widget build(BuildContext context) {
    Widget item(String id, IconData fb, String name, bool on, VoidCallback tap) => Expanded(
          child: GestureDetector(
            onTap: tap,
            behavior: HitTestBehavior.opaque,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              // 대표님 12-13: 안 고른 칸이 너무 옅어 한 단계 진하게 (kMute → kSub 쪽)
              DkIcon(id, size: 35, color: on ? kInk : Color.lerp(kSub, kInk, 0.15)!, fallback: fb),
              const SizedBox(height: 3),
              Text(name, maxLines: 1, overflow: TextOverflow.clip, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13, fontWeight: on ? FontWeight.w700 : FontWeight.w400, color: on ? kInk : Color.lerp(kSub, kInk, 0.15), letterSpacing: -0.3)),
            ]),
          ),
        );
    // 대표님 12-13: 바탕은 흰색, 가운데에 둥근 「글쓰기」(＋) 단추 — 예전 myDF 모바일 막대처럼 막대 위로 살짝 솟음
    final kids = <Widget>[
      for (final id in store.tabs)
        Builder(builder: (_) {
          final f = featOf(id);
          return item(id, f.icon, tr(f.name), cur == id, () => onGo(id));
        }),
    ];
    // 가운데 단추가 늘 화면 한가운데 오도록: 왼쪽 반·오른쪽 반을 같은 폭으로 나눠 담음 (칸 수가 홀수여도)
    final half = kids.length ~/ 2;
    final left = kids.sublist(0, half), right = kids.sublist(half);
    final bottom = MediaQuery.paddingOf(context).bottom;
    // 가운데 「＋」: 흰 원 + 옅은 테두리, 막대 위로 살짝만 솟음 (대표님 12-13 밤: 예전 myDF 모바일 막대처럼)
    const lift = 12.0;
    return SizedBox(
      height: 72 + bottom,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: Container(
            padding: EdgeInsets.only(bottom: bottom),
            // 바탕은 순 흰색 (테마 색 말고)
            decoration: BoxDecoration(color: const Color(0xFFFFFFFF), border: Border(top: BorderSide(color: kLine, width: 1))),
            // 대표님 12-13 밤: 가운데 원 밑에도 「글쓰기」 이름 — 다른 칸 이름과 같은 줄에
            child: Row(children: [
              ...left,
              SizedBox(
                width: 72,
                child: GestureDetector(
                  onTap: () => openNote(context, store.addMemo('')),
                  behavior: HitTestBehavior.opaque,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const SizedBox(height: 38),
                    Text(tr('글쓰기'), maxLines: 1, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13, color: Color.lerp(kSub, kInk, 0.15), letterSpacing: -0.3)),
                  ]),
                ),
              ),
              ...right,
            ]),
          ),
        ),
        Positioned(
          top: -lift,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              onTap: () => openNote(context, store.addMemo('')),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                  border: Border.all(color: kLineDark, width: 1),
                  boxShadow: [BoxShadow(color: gSkin.shadow.withValues(alpha: 0.12), blurRadius: 10)],
                ),
                child: Icon(Icons.add_rounded, size: 32, color: kInk),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// 옆에서 나오는 메뉴 (대표님 12-13: 모바일 홈페이지 메뉴처럼) — 홈 + 쓰는 기능 모두 + 설정
class _Menu extends StatelessWidget {
  final String cur;
  final ValueChanged<String> onGo;
  const _Menu({required this.cur, required this.onGo});

  @override
  Widget build(BuildContext context) {
    final ids = ['home', ...store.tabs, ...store.icons];
    Widget row(String id, IconData fb, String name, VoidCallback tap, {bool on = false, String sub = ''}) => InkWell(
          onTap: tap,
          child: Container(
            height: 50,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: on ? kSoft : null, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              id.isEmpty ? Icon(fb, size: 22, color: kInk) : DkIcon(id, size: 22, color: kInk, fallback: fb),
              const SizedBox(width: 14),
              Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: kInk, letterSpacing: -0.3))),
              if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 11.5, color: kMute)),
            ]),
          ),
        );
    Widget head(String t) => Padding(padding: const EdgeInsets.fromLTRB(24, 18, 24, 6), child: Text(t, style: TextStyle(fontSize: 12.5, color: kMute, fontWeight: FontWeight.w500)));
    return Drawer(
      backgroundColor: kPaper,
      width: math.min(310, MediaQuery.sizeOf(context).width * 0.82),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(18))),
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
            child: Row(children: [
              Text(tr(kAppName), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk, letterSpacing: -0.6)),
              const Spacer(),
              IconButton(
                onPressed: () {
                  Navigator.pop(context);
                  openMore(context);
                },
                icon: Icon(Icons.settings_outlined, size: 22, color: kSub),
                tooltip: tr('설정'),
              ),
            ]),
          ),
          Divider(height: 1, thickness: 1, color: kLine),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
              head(tr('기능')),
              for (final id in ids)
                Builder(builder: (_) {
                  final f = featOf(id);
                  return row(id, f.icon, tr(f.name), () => onGo(id), on: cur == id, sub: store.tabs.contains(id) ? tr('아래') : '');
                }),
              Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, thickness: 1, color: kLine)),
              row('', Icons.tune_rounded, tr('기능 고르기 · 순서'), () {
                Navigator.pop(context);
                openMore(context);
              }),
              row('', Icons.cloud_upload_outlined, tr('데이터 백업'), () {
                Navigator.pop(context);
                openBackup(context);
              }),
              // 대표님 12-13 밤: 지운 것 되살리기
              row('', Icons.delete_outline_rounded, tr('휴지통'), () {
                Navigator.pop(context);
                openTrash(context);
              }, sub: store.trash.isEmpty ? '' : '${store.trash.length}'),
            ]),
          ),
        ]),
      ),
    );
  }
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
