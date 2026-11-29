// 홈 — 오늘 한눈에. 맨 위는 여전히 「탁 적는 칸」(메모가 먼저), 그 아래로 켜 둔 기능만 한 묶음씩.
import 'package:flutter/material.dart';

import '../core/feature.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/weather.dart';
import 'cal.dart';
import 'diary.dart';
import 'memo.dart';
import 'money.dart';
import 'todo.dart';
import 'weather.dart';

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
        listenable: Listenable.merge([store, wx]),
        builder: (ctx, _) {
          final now = DateTime.now();
          final today = ymd(now);
          final plans = store.plansOn(today);
          final annToday = store.annivsOn(now);
          final open = store.todos.where((t) => !t.done).toList()..sort((a, b) => b.at.compareTo(a.at));
          final soon = store.annivsSorted(now).where((a) => a.left(now) > 0 && a.left(now) <= 60).take(3).toList();
          final memos = (List<Memo>.from(store.memos)..sort((a, b) => b.at.compareTo(a.at))).take(3).toList();
          final onAlarms = store.alarms.where((a) => a.on).toList()..sort((a, b) => a.nextAt(now).compareTo(b.nextAt(now)));
          final w = wx.data;

          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 26, kPadR, 60),
            children: [
              // 날짜(크게) + 날씨(오른쪽, 누르면 날씨 탭)
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${now.day}', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 62, fontWeight: FontWeight.w700, height: 0.95, letterSpacing: -3, color: headInk(context))),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${now.year}. ${now.month}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w300, color: headSub(context), height: 1.2)),
                    const SizedBox(height: 2),
                    Text(wkLong(now), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: headInk(context), height: 1.2, letterSpacing: -0.4)),
                  ]),
                ),
              ]),
              // 날씨 한 줄 (누르면 자세히). 띠가 있는 테마에서는 띠 아래로 내린다
              SizedBox(height: gSkin.bandFrom != null ? 32 : 16),
              GestureDetector(
                onTap: () => openWeather(context),
                behavior: HitTestBehavior.opaque,
                child: Row(children: [
                  Icon(w == null ? Icons.wb_cloudy_outlined : wxInfo(w.code).$2, size: 17, color: kInk),
                  const SizedBox(width: 7),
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
              const SizedBox(height: 22),
              QuickInput(hint: tr('떠오른 것 적기'), multi: true, onSubmit: (t) {
                store.addMemo(t);
                toast(context, tr('메모에 적었어요'));
              }),
              // 홈 아이콘으로 둔 기능 (탭 자리를 쓰지 않고 여기서 바로 연다)
              if (store.icons.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 4, runSpacing: 10, children: [
                  for (final id in store.icons)
                    GestureDetector(
                      onTap: () => jumpTo(id),
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 62,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(featOf(id).icon, size: 26, color: kInk),
                          const SizedBox(height: 5),
                          FittedBox(fit: BoxFit.scaleDown, child: Text(tr(featOf(id).name), maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kSub, letterSpacing: -0.3))),
                        ]),
                      ),
                    ),
                ]),
              ],

              // 오늘
              Sec(tr('오늘'), thin: plans.isEmpty && annToday.isEmpty ? tr('일정 없음') : tr('{0}건', [plans.length + annToday.length]), more: store.shows('cal') ? tr('일정') : null, onMore: () => jumpTo('cal')),
              if (plans.isEmpty && annToday.isEmpty)
                Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text(tr('오늘은 비어 있어요.'), style: TextStyle(fontSize: 13.5, color: kMute, fontWeight: FontWeight.w300))),
              for (final a in annToday) _Line(left: tr('기념일'), leftColor: kRed, text: a.title),
              for (final p in plans) _Line(left: p.time.isEmpty ? tr('하루') : p.time, leftColor: kBlue, text: p.title, onTap: () => openSheet(context, PlanSheet(p))),

              // 할 일
              if (store.shows('todo')) ...[
                Sec(tr('할 일'), thin: open.isEmpty ? tr('모두 끝냄') : tr('{0}개 남음', [open.length]), more: tr('전체'), onMore: () => jumpTo('todo')),
                for (final t in open.take(3))
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GestureDetector(
                      onTap: () => store.toggleTodo(t),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
                        child: Container(width: 19, height: 19, decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(6), border: Border.all(color: kMute, width: 1))),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => openSheet(context, TodoSheet(t)),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Text(ka(t.text), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3)),
                        ),
                      ),
                    ),
                  ]),
                if (open.length > 3) Padding(padding: const EdgeInsets.only(top: 2), child: Text(tr('외 {0}개', [open.length - 3]), style: TextStyle(fontSize: 11.5, color: kMute))),
              ],

              // 다가오는 기념일 + 다음 알람: 짧은 것끼리 한 줄에 둘
              if ((store.shows('dday') && soon.isNotEmpty) || (store.shows('alarm') && onAlarms.isNotEmpty)) ...[
                const SizedBox(height: 22),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (store.shows('dday') && soon.isNotEmpty)
                      Expanded(
                        child: _Card(
                          onTap: () => jumpTo('dday'),
                          label: tr('다가오는 기념일'),
                          big: dLabel(soon.first.left(now)),
                          text: soon.first.title,
                          sub: soon.length > 1 ? tr('다음 {0} {1}', [soon[1].title, dLabel(soon[1].left(now))]) : '',
                        ),
                      ),
                    if (store.shows('dday') && soon.isNotEmpty && store.shows('alarm') && onAlarms.isNotEmpty) const SizedBox(width: 10),
                    if (store.shows('alarm') && onAlarms.isNotEmpty)
                      Expanded(
                        child: _Card(
                          onTap: () => jumpTo('alarm'),
                          label: tr('다음 알람'),
                          big: onAlarms.first.time,
                          text: onAlarms.first.label.isEmpty ? tr('알람') : onAlarms.first.label,
                          sub: '${dayLabel(onAlarms.first.nextAt(now), now)} · ${onAlarms.first.daysText}',
                        ),
                      ),
                  ]),
                ),
              ],

              // 장보기·가계부 (탭을 켠 경우에만 한 줄씩)
              if (store.shows('shop') && store.shops.any((s) => !s.done)) ...[
                Sec(tr('장보기'), thin: tr('{0}개 남음', [store.shops.where((s) => !s.done).length]), more: tr('전체'), onMore: () => jumpTo('shop')),
                _Line(left: tr('살 것'), leftColor: kBlue, text: store.shops.where((s) => !s.done).take(4).map((s) => s.text).join(', '), onTap: () => jumpTo('shop')),
              ],
              if (store.shows('money')) ...[
                Sec(tr('가계부'), thin: monthName(now.month), more: tr('전체'), onMore: () => jumpTo('money')),
                _Line(left: tr('쓴 돈'), leftColor: kBlue, text: '${won(store.spentIn(now))}${tr(' 원')}', onTap: () => jumpTo('money')),
              ],

              // 오늘 일기 (일기 탭을 켠 경우)
              if (store.shows('diary')) ...[
                Sec(tr('오늘 일기'), more: tr('전체'), onMore: () => jumpTo('diary')),
                _Line(
                  left: store.diaryOn(today) == null ? tr('쓰기') : tr('일기'),
                  leftColor: kBlue,
                  leftBold: true,
                  text: store.diaryOn(today) == null ? tr('오늘 하루는 어땠나요?') : (firstLine(store.diaryOn(today)!.text).isEmpty ? tr('사진·필기 일기') : firstLine(store.diaryOn(today)!.text)),
                  onTap: () => openDiary(context, now),
                ),
              ],

              // 최근 메모
              if (!store.hidden('memo')) ...[
              Sec(tr('최근 메모'), thin: '${store.memos.length}', more: store.shows('memo') ? tr('전체') : null, onMore: () => jumpTo('memo')),
              if (memos.isEmpty) Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text(tr('아직 적은 것이 없어요.'), style: TextStyle(fontSize: 13.5, color: kMute, fontWeight: FontWeight.w300))),
              for (final m in memos) _Line(left: ymd(m.time) == today ? hm(m.time) : '${m.time.month}.${m.time.day}', leftColor: kMute, leftBold: false, text: m.title, onTap: () => openSheet(context, MemoSheet(m))),
              ],
            ],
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
  const _Line({required this.left, required this.leftColor, required this.text, this.onTap, this.leftBold = true});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 43 * fz(context),
              child: Padding(
                padding: const EdgeInsets.only(top: 1.5),
                child: Text(left, style: TextStyle(fontSize: 12, fontWeight: leftBold ? FontWeight.w700 : FontWeight.w400, color: leftColor, letterSpacing: -0.2)),
              ),
            ),
            Expanded(child: Text(ka(text), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
          ]),
        ),
      );
}

class _Card extends StatelessWidget {
  final String label;
  final String big;
  final String text;
  final String sub;
  final VoidCallback onTap;
  const _Card({required this.label, required this.big, required this.text, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 13),
          decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLineDark, width: 1), boxShadow: kShadow),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w300, color: kSub)),
            const SizedBox(height: 6),
            Text(big, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700, color: kInk, height: 1, letterSpacing: -1)),
            const SizedBox(height: 7),
            Text(ka(text), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.3)),
            if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: kMute))),
          ]),
        ),
      );
}
