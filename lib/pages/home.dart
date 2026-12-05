// 홈 — 오늘 한눈에. 날짜·날씨 → 오늘 → 할 일 → 「탁 적는 칸」 → 살 것 → 홈 아이콘(한 줄) → 최근 메모 (대표님 11-30 순서).
import 'package:flutter/material.dart';

import '../core/feature.dart';
import '../core/icons.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/weather.dart';
import 'backup.dart';
import 'cal.dart';
import 'care.dart';
import 'memo.dart';
import 'months.dart';
import 'todo.dart';
import 'shop.dart';
import 'split.dart';
import 'weather.dart';

// ── 입체 그림 (대표님 12-02): 테마가 art3d 면 가는 선 아이콘 대신 그 테마 색으로 그린 입체 그림. 없으면 선 아이콘 그대로
const _k3d = {'memo', 'diary', 'todo', 'cal', 'keep', 'link', 'shop', 'money', 'card', 'dday', 'alarm', 'soon', 'months'};
Widget dkArt(String id, double size, {required Color color, IconData? fallback}) {
  Widget line() => DkIcon(id, size: size, color: color, fallback: fallback);
  if (!gSkin.art3d || !_k3d.contains(id)) return line();
  return Image.asset(artPath(id == 'months' ? 'cal' : id), width: size, height: size, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => line());
}

/// 테마 묶음에 맞춘 입체 그림 파일 (날씨 그림은 모든 테마 공통)
String artPath(String name) => name.startsWith('wx_') || gSkin.artSet.isEmpty ? 'assets/art/a_$name.png' : 'assets/art/a_${gSkin.artSet}_$name.png';

Widget _artImg(String name, double size) => Image.asset(artPath(name), width: size, height: size, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => SizedBox(width: size, height: size));

// 날씨 입체 그림 (날씨 코드 → 그림)
String _wxArt(int c) {
  if (c == 0) return 'wx_sun';
  if (c == 1 || c == 2) return 'wx_sun_cloud';
  if (c >= 51 && c <= 67 || c >= 80 && c <= 82) return 'wx_rain';
  if (c >= 71 && c <= 77 || c == 85 || c == 86) return 'wx_snow';
  if (c >= 95) return 'wx_rain_heavy';
  return 'wx_overcast';
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    wx.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, wx, todoPending]),
        builder: (ctx, _) {
          final now = DateTime.now();
          final today = ymd(now);
          final plans = store.plansOn(today);
          final annToday = store.annivsOn(now);
          final open = store.todos.where((t) => !t.done).toList()..sort((a, b) => b.at.compareTo(a.at));
          // 다가오는 기념일은 일주일 안에 든 것만 (대표님 12-03: 한참 남은 것까지 두 줄로 띄우면 공간 낭비)
          final soon = store.annivsSorted(now).where((a) => a.left(now) > 0 && a.left(now) <= 7).take(3).toList();
          // 홈 아래에는 고정해 둔 메모만 (대표님 11-30)
          final memos = (store.memos.where((m) => m.pin).toList()..sort((a, b) => b.at.compareTo(a.at))).take(5).toList();
          final onAlarms = store.alarms.where((a) => a.on).toList()..sort((a, b) => a.nextAt(now).compareTo(b.nextAt(now)));
          final w = wx.data;

          // 아래로 당기면 새로 읽기 — 날씨·오늘 내용 다시 (대표님 12-03)
          return RefreshIndicator(
            color: kBlue,
            backgroundColor: kField,
            onRefresh: () async {
              await wx.load(force: true);
              store.refresh();
            },
            child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(kPad, 26, kPadR, 60),
            children: [
              // 날짜(크게) + 날씨(오른쪽, 누르면 날씨 탭)
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${now.day}', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 62, fontWeight: FontWeight.w700, height: 0.95, letterSpacing: -3, color: headInk(context))),
                // 큰 날짜와 연·요일 사이 가는 세로줄 (대표님 시안 11-30)
                Container(width: 1, height: 38, margin: const EdgeInsets.fromLTRB(12, 0, 12, 8), color: headSub(context).withValues(alpha: 0.28)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${now.year}. ${now.month}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w300, color: headSub(context), height: 1.2)),
                    const SizedBox(height: 2),
                    Text(wkLong(now), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: headInk(context), height: 1.2, letterSpacing: -0.4)),
                  ]),
                ),
                const Spacer(),
                // 여러 달 달력 (약하게 — 대표님 11-30). 누르면 창으로 뜬다
                if (store.shows('cal'))
                  GestureDetector(
                    onTap: () => openMonths(context),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 6),
                      child: Container(
                        // 흰 상자에 담으면 빌려 온 것처럼 따로 논다 하심(대표님 11-30) → 상자 없이 아이콘만 (남색 노트에서는 공책 그림 위에 그려 둔 것처럼)
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        child: gSkin.art3d ? dkArt('months', 46, color: kSecInk) : DkIcon('months', size: 28, color: kSecInk.withValues(alpha: 0.8)),
                      ),
                    ),
                  ),
              ]),
              // 날씨 한 줄 (누르면 자세히). 띠가 있는 테마에서는 띠 아래로 내린다
              // 한국에서만 자동으로 나온다. 숨길 때는 빈칸 없이 아래를 당겨 올린다 (대표님 11-30)
              if (wxOn) SizedBox(height: gSkin.bandFrom != null ? 32 : 16),
              if (wxOn) GestureDetector(
                onTap: () => openWeather(context),
                behavior: HitTestBehavior.opaque,
                child: Row(children: [
                  if (gSkin.art3d && w != null) _artImg(_wxArt(w.code), 24) else Icon(w == null ? Icons.wb_cloudy_outlined : wxInfo(w.code).$2, size: 17, color: kInk),
                  SizedBox(width: gSkin.art3d && w != null ? 6 : 7),
                  Expanded(
                    child: w == null
                        ? Text(wx.failed ? tr('{0} 날씨를 받아 오지 못했어요', [tr(store.placeName)]) : tr('{0} 날씨 받아 오는 중…', [tr(store.placeName)]), style: TextStyle(fontSize: 13, color: kMute, fontWeight: FontWeight.w300))
                        : Text.rich(
                            TextSpan(children: [
                              TextSpan(text: '${w.temp.round()}°', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kInk)),
                              TextSpan(text: '  ${wxInfo(w.code).$1}', style: TextStyle(fontWeight: FontWeight.w500, color: kInk)),
                              TextSpan(
                                  text: w.days.isEmpty ? '  ·  ${tr(store.placeName)}' : tr('  ·  {0}  ·  최고 {1}° 최저 {2}°', [tr(store.placeName), w.days.first.hi.round(), w.days.first.lo.round()]),
                                  style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, letterSpacing: -0.2),
                          ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 17, color: kSub),
                ]),
              ),
              SizedBox(height: !wxOn && gSkin.bandFrom != null ? 22 : 6),
              // 7일 넘게 백업을 안 했으면 한 줄로 알림 (대표님 11-30)
              if (store.needBackup) const BackupNudge(),
              if (store.dropInfo != null) const DropNudge(),
              // ── 묶음마다 상자 하나씩 (대표님 11-30: 줄줄이 이어져 구분이 안 됨 → 구획 정리)
              // 오늘: 오늘 일정과 오늘인 기념일만
              _Zone(children: [
                _ZoneHead('cal', tr('오늘'), thin: plans.isEmpty && annToday.isEmpty ? tr('일정 없음') : tr('{0}건', [plans.length + annToday.length]), more: store.shows('cal') ? tr('일정') : null, onMore: () => jumpTo('cal')),
                if (plans.isEmpty && annToday.isEmpty)
                  gSkin.art3d
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(children: [_artImg('empty', 46), const SizedBox(width: 10), Text(tr('오늘은 비어 있어요.'), style: TextStyle(fontSize: 13.5, color: kSub, fontWeight: FontWeight.w400))]),
                        )
                      : Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(tr('오늘은 비어 있어요.'), style: TextStyle(fontSize: 13.5, color: kMute, fontWeight: FontWeight.w300))),
                for (final a in annToday) _Line(left: tr('기념일'), leftColor: kRed, text: a.title),
                for (final p in plans) _Line(left: p.time.isEmpty ? tr('하루') : p.time, leftColor: kBlue, text: p.title, onTap: () => openSheet(context, PlanSheet(p))),
              ]),

              // 다가오는 것: 일주일 안 기념일(D-며칠) · 오늘 울릴 알람 — 상자 없이 작은 한 줄 (대표님 12-03)
              Builder(builder: (context) {
                final bits = <InlineSpan>[];
                void add(String tag, Color c, String text) {
                  if (bits.isNotEmpty) bits.add(TextSpan(text: '   ·   ', style: TextStyle(color: kMute, fontWeight: FontWeight.w300)));
                  bits.add(TextSpan(text: '$tag ', style: TextStyle(fontWeight: FontWeight.w700, color: c)));
                  bits.add(TextSpan(text: text, style: TextStyle(fontWeight: FontWeight.w500, color: kInk)));
                }
                if (store.shows('dday')) {
                  for (final a in soon) {
                    add(dLabel(a.left(now)), kRed, a.title);
                  }
                }
                if (store.shows('alarm') && onAlarms.isNotEmpty) {
                  final al = onAlarms.first;
                  final at = al.nextAt(now);
                  if (dayOnly(at) == dayOnly(now)) add(al.time, kSub, al.label.isEmpty ? tr('알람') : al.label);
                }
                if (bits.isEmpty) return const SizedBox.shrink();
                return GestureDetector(
                  onTap: () => jumpTo(store.shows('dday') && soon.isNotEmpty ? 'dday' : 'alarm'),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 9, 0, 3),
                    child: Row(children: [
                      dkArt('soon', gSkin.art3d ? 20 : 16, color: kSub),
                      const SizedBox(width: 8),
                      Expanded(child: Text.rich(TextSpan(children: bits), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, letterSpacing: -0.3))),
                    ]),
                  ),
                );
              }),

              // 할 일
              if (store.shows('todo')) _Zone(children: [
                _ZoneHead('todo', tr('할 일'), thin: open.isEmpty ? tr('모두 끝냄') : tr('{0}개 남음', [open.length]), more: tr('전체'), onMore: () => jumpTo('todo')),
                if (open.isEmpty && gSkin.art3d)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [_artImg('done', 44), const SizedBox(width: 10), Text(tr('할 일을 모두 끝냈어요.'), style: TextStyle(fontSize: 13.5, color: kSub, fontWeight: FontWeight.w400))]),
                  ),
                for (final t in open.take(3))
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GestureDetector(
                      onTap: () => tapTodo(context, t),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
                        child: Container(width: 19, height: 19, decoration: BoxDecoration(color: todoChecked(t) ? kInk : kField, borderRadius: BorderRadius.circular(4), border: Border.all(color: todoChecked(t) ? kInk : kMute, width: 1)), child: todoChecked(t) ? Icon(Icons.check_rounded, size: 14, color: kOnInk) : null),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => openSheet(context, TodoSheet(t)),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Text(ka(t.text), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: todoChecked(t) ? kMute : kInk, letterSpacing: -0.3, decoration: todoChecked(t) ? TextDecoration.lineThrough : null, decorationColor: kMute)),
                        ),
                      ),
                    ),
                  ]),
                if (open.length > 3) Padding(padding: const EdgeInsets.only(top: 2, bottom: 4), child: Text(tr('외 {0}개', [open.length - 3]), style: TextStyle(fontSize: 11.5, color: kMute))),
              ]),

              // 떠오른 것 적기 — 오늘·할 일 아래 (대표님 11-30)
              const SizedBox(height: 8),
              QuickInput(hint: tr('떠오른 것 적기'), multi: true, onSubmit: (t) {
                // 「살 것 우유」「장보기 우유」처럼 적거나 말하면 살 것으로 보낸다 (대표님 11-30)
                final buy = shopWords(t);
                if (buy != null && store.uses('shop')) {
                  store.addShop(buy);
                  toast(context, tr('살 것에 적었어요'));
                  return;
                }
                // 여러 날 일정이 적힌 글이면 메모로 두되, 일정으로 나눌지 바로 보여 준다
                if (store.uses('cal') && splitPlans(t, DateTime.now()).length >= 2) {
                  store.addMemo(t);
                  openSheet(context, SplitSheet(text: t));
                  return;
                }
                store.addMemo(t);
                toast(context, tr('메모에 적었어요'));
              }),

              // 살 것 (쓰는 경우에만 한 줄)
              if (store.shows('shop') && store.shops.any((s) => !s.done)) _Zone(children: [
                _ZoneHead('shop', tr('살 것'), thin: tr('{0}개 남음', [store.shops.where((s) => !s.done).length]), more: tr('전체'), onMore: () => jumpTo('shop')),
                _Line(left: tr('살 것'), leftColor: kBlue, text: store.shops.where((s) => !s.done).take(4).map((s) => s.text).join(', '), onTap: () => jumpTo('shop')),
              ]),

              // 나의 관리 — 오늘 체크 다섯 칸만 (몸무게 숫자는 보이지 않음, 대표님 12-03)
              if (store.shows('care'))
                GestureDetector(
                  onTap: () => jumpTo('care'),
                  behavior: HitTestBehavior.opaque,
                  child: _Zone(children: [
                    _ZoneHead('care', tr('나의 관리'), thin: tr('오늘 {0} / 5', [careChecks(store.cares[today] ?? CareDay(day: today)).where((e) => e).length]), more: tr('전체'), onMore: () => jumpTo('care')),
                    const CareTodayRow(),
                  ]),
                ),

              // 가계부·일기는 홈에 내용을 보이지 않는다 (남이 볼 수 있는 화면 — 대표님 11-30)

              // 홈 아이콘으로 둔 기능 — 최근 메모 바로 위 (대표님 11-30). 탭 자리를 쓰지 않고 여기서 바로 연다
              if (store.icons.isNotEmpty) ...[
                const SizedBox(height: 7),
                // 한 줄에 다섯 칸(칸마다 너비의 20%), 여섯째부터는 다음 줄로 (대표님 12-01, 전에는 옆으로 밀기). 상자 없이 아이콘과 이름만
                LayoutBuilder(builder: (context, box) {
                  final w = box.maxWidth / 5;
                  return Wrap(children: [
                    for (final id in store.icons)
                      GestureDetector(
                        onTap: () => jumpTo(id),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: w,
                          padding: const EdgeInsets.fromLTRB(2, 9, 2, 7),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            dkArt(id, gSkin.art3d ? 46 : 37.5, color: kInk, fallback: featOf(id).icon),
                            SizedBox(height: gSkin.art3d ? 3 : 5),
                            FittedBox(fit: BoxFit.scaleDown, child: Text(tr(featOf(id).name), maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kSub, letterSpacing: -0.3))),
                          ]),
                        ),
                      ),
                  ]);
                }),
              ],

              // 고정 메모 — 메모 화면과 같은 붙임쪽지 모양으로 (대표님 11-30). 고정한 것이 없으면 아무것도 안 나온다
              if (!store.hidden('memo') && memos.isNotEmpty) ...[
                const SizedBox(height: 16),
                LayoutBuilder(builder: (context, box) {
                  final two = box.maxWidth >= 600; // 넓은 화면은 둘씩
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < memos.length; i += two ? 2 : 1)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: two
                            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Expanded(child: MemoNote(memos[i])),
                                const SizedBox(width: 14),
                                Expanded(child: i + 1 < memos.length ? MemoNote(memos[i + 1]) : const SizedBox.shrink()),
                              ])
                            : MemoNote(memos[i]),
                      ),
                  ]);
                }),
              ],
              const SizedBox(height: 8),
            ],
          ),
          );
        },
      );
}

class _Line extends StatelessWidget {
  final String left;
  final Color leftColor;
  final bool leftBold;
  final String text;
  final VoidCallback? onTap;
  final bool one; // 한 줄로만
  const _Line({required this.left, required this.leftColor, required this.text, this.onTap, this.leftBold = true, this.one = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // 시각·D-며칠은 옅은 알약 칸에 (색은 글자색을 옅게), 날짜처럼 흐린 것은 칸 없이
            ConstrainedBox(
              constraints: BoxConstraints(minWidth: 50 * fz(context)),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: leftBold
                    ? Container(
                        padding: const EdgeInsets.fromLTRB(7, 3, 7, 3.5),
                        decoration: BoxDecoration(color: leftColor.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(4)),
                        child: Text(left, style: TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w700, color: leftColor, letterSpacing: -0.2)),
                      )
                    : Padding(padding: const EdgeInsets.only(top: 3), child: Text(left, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: leftColor, letterSpacing: -0.2))),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(ka(text), maxLines: one ? 1 : 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
          ]),
        ),
      );
}


/// 홈의 한 구획 — 상자 하나 (둥근 모서리 · 1px 옅은 선 · 옅고 고른 그림자). 색은 모두 테마 값이라 어느 테마에서나 같은 틀로 쓴다.
class _Zone extends StatelessWidget {
  final List<Widget> children;
  const _Zone({required this.children});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.fromLTRB(12, 11, 14, 7),
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1), boxShadow: kShadow),
        // 머리 아래 줄들 사이에 가는 줄을 넣는다 (대표님 시안 11-30)
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i >= 2) Padding(padding: const EdgeInsets.only(left: 2), child: Divider(height: 1, thickness: 1, color: kLine.withValues(alpha: 0.7))),
            children[i],
          ],
        ]),
      );
}

/// 구획 머리 — 아이콘 + 이름(옅은 칸) · 건수 · 오른쪽에 「전체 ›」, 그 아래 가는 줄 (대표님 시안 11-30 을 테마 공통 틀로)
class _ZoneHead extends StatelessWidget {
  final String icon;
  final String label;
  final String thin;
  final String? more;
  final VoidCallback? onMore;
  const _ZoneHead(this.icon, this.label, {this.thin = '', this.more, this.onMore});
  @override
  Widget build(BuildContext context) {
    // 이름 칸: 보내기 단추 색(테마의 파랑)을 70% 로 옅게 — 짙은 색은 그것만 보여서 (대표님 11-30)
    // 테마가 정한 색이 있으면 그대로, 없으면 강조색을 옅게. 글자는 늘 흰색 (대표님 12-01: 어두운 칸에 검은 글자였음)
    final chip = gSkin.chip ?? Color.alphaBlend(kBlue.withValues(alpha: 0.7), kField);
    const on = Colors.white;
    // 입체 그림 테마 (대표님 12-02): 파란 칸이 세 번 되풀이돼 무거워 → 칸 없이 입체 그림 + 진한 이름
    final art = gSkin.art3d;
    return Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          if (art) ...[
            dkArt(icon, 26, color: kInk),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13.5, height: 1.2, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.4)),
          ] else
          Container(
            // 머리 이름은 읽는 내용이 아니라 작게 (80% — 대표님 11-30)
            padding: const EdgeInsets.fromLTRB(7, 4, 9, 4),
            decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(5)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              DkIcon(icon, size: 17, color: on),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, color: on, letterSpacing: -0.3)),
            ]),
          ),
          if (thin.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(thin, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w300, color: kMute)),
          ],
          const Spacer(),
          if (more != null)
            GestureDetector(
              onTap: onMore,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 10, top: 5, bottom: 5),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(more!, style: TextStyle(fontSize: 10.5, color: kSub)),
                  Icon(Icons.chevron_right_rounded, size: 14, color: kSub),
                ]),
              ),
            ),
        ]),
        Padding(padding: const EdgeInsets.only(left: 2, top: 7, bottom: 3), child: Divider(height: 1, thickness: 1, color: kLine)),
      ]);
  }
}
