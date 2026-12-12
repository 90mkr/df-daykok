// 일정 — 달력은 뒤쪽 탭. 날짜를 누르고 아래 칸에 바로 적는다.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/att.dart';
import '../core/speak.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'diary.dart' show MoodFace, hasMood, openDiary;
import 'split.dart';
import 'todo.dart' show tapTodo, todoChecked, todoPending, TodoSheet;

/// 그날 붙인 사진들 (일기 · 메모 · 나의 관리 식사 사진) — 달력 칸에 비치고, 고른 날 아래에 줄로 (대표님 12-06: 달력이 재미있게)
List<String> photosOn(String day) => [
      ...?store.diaryOn(day)?.atts,
      for (final m in store.memos)
        if (ymd(m.time) == day) ...m.atts,
      ...?store.cares[day]?.ph.values,
    ];

class CalPage extends StatefulWidget {
  const CalPage({super.key});
  @override
  State<CalPage> createState() => _CalPageState();
}

class _CalPageState extends State<CalPage> {
  late DateTime _month; // 보고 있는 달의 1일
  late DateTime _sel; // 고른 날
  String _time = ''; // 새 일정 시간 (없으면 하루 일정)

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _sel = DateTime(n.year, n.month, n.day);
    _month = DateTime(n.year, n.month, 1);
  }

  void _move(int d) => setState(() => _month = DateTime(_month.year, _month.month + d, 1));

  void _today() {
    final n = DateTime.now();
    setState(() {
      _sel = DateTime(n.year, n.month, n.day);
      _month = DateTime(n.year, n.month, 1);
    });
  }

  /// 그날 사진 모두 (+숫자를 눌렀을 때)
  void _allPhotos(List<String> ps) => showDialog<void>(
        context: context,
        barrierColor: kInk.withValues(alpha: 0.16),
        builder: (c) => Dialog(
          backgroundColor: kPaper,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: kLineDark, width: 1)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final p in ps) GestureDetector(onTap: () => viewAtt(c, p), child: ClipRRect(borderRadius: BorderRadius.circular(7), child: AttImage(p))),
              ],
            ),
          ),
        ),
      );

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: tr('몇 시 일정인가요?'));
    if (t == null || !mounted) return;
    setState(() => _time = '${two(t.hour)}:${two(t.minute)}');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final today = ymd(now);
          // 날짜별 일정 수 · 메모 있는 날
          final count = <String, int>{};
          for (final p in store.plans) {
            count[p.day] = (count[p.day] ?? 0) + 1;
          }
          // 날짜를 정한 할 일도 그날 칸에 (대표님 12-13)
          for (final t in store.todos) {
            if (t.day.isNotEmpty && !t.done) count[t.day] = (count[t.day] ?? 0) + 1;
          }
          final memoDays = <String>{for (final m in store.memos) ymd(m.time)};
          // 이 달 날짜마다 첫 사진 (칸에 비침)
          final photoOf = <String, String>{};
          for (var i = 1; i <= DateTime(_month.year, _month.month + 1, 0).day; i++) {
            final k = ymd(DateTime(_month.year, _month.month, i));
            final ps = photosOn(k);
            if (ps.isNotEmpty) photoOf[k] = ps.first;
          }
          final anns = store.annivsOn(_sel);

          // 달력 칸: 일요일부터
          final lead = _month.weekday % 7; // 1일 앞 빈 칸 수
          final days = DateTime(_month.year, _month.month + 1, 0).day;
          final cells = ((lead + days) / 7).ceil() * 7;

          final selKey = ymd(_sel);
          final plans = store.plansOn(selKey);
          final todos = store.todos.where((t) => t.day == selKey).toList()..sort((a, b) => (a.done ? 1 : 0) - (b.done ? 1 : 0));
          final memos = store.memos.where((m) => ymd(m.time) == selKey).toList()..sort((a, b) => a.at.compareTo(b.at));
          final diary = store.diaryOn(selKey);
          final selPhotos = photosOn(selKey);

          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(monthName(_month.month),
                  thin: '${_month.year}',
                  right: Row(mainAxisSize: MainAxisSize.min, children: [
                    GestureDetector(
                      onTap: _today,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 30,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
                        child: Text(tr('오늘'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kInk)),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _Arrow(Icons.chevron_left_rounded, () => _move(-1)),
                    _Arrow(Icons.chevron_right_rounded, () => _move(1)),
                  ])),
              const SizedBox(height: 16),
              // 달력을 상자 하나에 담고, 날짜 칸은 원이 아니라 둥근 네모로 (대표님 11-30: 엉성해 보임)
              Container(
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1), boxShadow: kShadow),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Center(
                          child: Text([tr('일'), tr('월'), tr('화'), tr('수'), tr('목'), tr('금'), tr('토')][i],
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: i == 0 ? kRed : (i == 6 ? kBlue : kSub))),
                        ),
                      ),
                  ]),
                  Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 5), child: Divider(height: 1, thickness: 1, color: kLine)),
                  for (var r = 0; r < cells ~/ 7; r++)
                    Row(children: [
                      for (var c = 0; c < 7; c++)
                        Expanded(
                          child: Builder(builder: (_) {
                            final n = r * 7 + c - lead + 1;
                            if (n < 1 || n > days) return const SizedBox(height: 54);
                            final d = DateTime(_month.year, _month.month, n);
                            final key = ymd(d);
                            final isSel = key == selKey;
                            final isToday = key == today;
                            final np = count[key] ?? 0; // 일정 수
                            final hasAnn = store.annivs.any((a) => a.on(d));
                            final photo = photoOf[key];
                            final moodN = store.diaryOn(key)?.mood ?? 0;
                            final mood = hasMood(moodN) ? moodN : null;
                            return GestureDetector(
                              onTap: () => setState(() => _sel = d),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                height: 50,
                                margin: const EdgeInsets.all(2),
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  // 일정 있는 날은 칸에 옅은 파란 바탕, 기념일은 옅은 빨강
                                  color: isSel ? kInk : (np > 0 ? kBlue.withValues(alpha: 0.12) : (hasAnn ? kRed.withValues(alpha: 0.09) : Colors.transparent)),
                                  borderRadius: BorderRadius.circular(7),
                                  border: isToday && !isSel ? Border.all(color: kInk, width: 1) : null,
                                ),
                                child: Stack(fit: StackFit.expand, children: [
                                  // 사진 있는 날: 그날 사진이 칸에 비침 (고른 날은 또렷하게)
                                  if (photo != null) ...[
                                    Opacity(opacity: isSel ? 0.9 : 0.55, child: AttImage(photo)),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
                                          (isSel ? kInk : kField).withValues(alpha: isSel ? 0.35 : 0.55),
                                          (isSel ? kInk : kField).withValues(alpha: isSel ? 0.1 : 0.15),
                                        ]),
                                      ),
                                    ),
                                  ],
                                  Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Text('$n',
                                        style: TextStyle(
                                          fontSize: 14,
                                          height: 1.2,
                                          fontWeight: isSel || isToday || photo != null ? FontWeight.w700 : FontWeight.w400,
                                          color: isSel ? kOnInk : (c == 0 ? kRed : (c == 6 ? kBlue : kInk)),
                                        )),
                                    const SizedBox(height: 3),
                                    // 일기 기분 얼굴 · 기념일 케이크 · 일정 점(둘 이상이면 두 개) · 메모만 있는 날 옅은 점
                                    SizedBox(
                                      height: 12,
                                      child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
                                        if (mood != null) Padding(padding: const EdgeInsets.only(right: 2), child: MoodFace(mood, size: 14, lineColor: isSel ? kOnInk : kInk)),
                                        if (hasAnn) Padding(padding: const EdgeInsets.only(right: 2), child: Icon(Icons.cake_outlined, size: 12, color: isSel ? kOnInk : kRed)),
                                        if (np > 0) _Dot(isSel ? kOnInk : kBlue),
                                        if (np > 1) Padding(padding: const EdgeInsets.only(left: 2.5), child: _Dot(isSel ? kOnInk : kBlue)),
                                        if (np == 0 && !hasAnn && mood == null && photo == null && memoDays.contains(key)) _Dot(kLineDark),
                                      ]),
                                    ),
                                  ]),
                                ]),
                              ),
                            );
                          }),
                        ),
                    ]),
                ]),
              ),
              const SizedBox(height: 18),
              // 고른 날
              Text.rich(TextSpan(children: [
                TextSpan(text: tr('{0}일', [_sel.day]), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 21, letterSpacing: -0.8)),
                TextSpan(text: '  ${wkLong(_sel)}', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 14, color: kSub)),
                if (selKey == today) TextSpan(text: tr('  오늘'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: kBlue)),
              ]), style: TextStyle(color: kInk, height: 1.2)),
              const SizedBox(height: 12),
              QuickInput(
                hint: tr('일정 적기'),
                extra: GestureDetector(
                  onTap: _time.isEmpty ? _pickTime : () => setState(() => _time = ''),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 30,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: _time.isEmpty ? kLineDark : kBlue, width: 1)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(_time.isEmpty ? Icons.schedule_rounded : Icons.close_rounded, size: 13, color: _time.isEmpty ? kSub : kBlue),
                      const SizedBox(width: 4),
                      Text(_time.isEmpty ? tr('시간') : _time, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: _time.isEmpty ? kSub : kBlue)),
                    ]),
                  ),
                ),
                onSubmit: (t) {
                  // 여러 날 일정이 적힌 글이면 나눠서 넣을지 미리 보여 준다
                  if (splitPlans(t, DateTime.now()).length >= 2) {
                    openSheet(context, SplitSheet(text: t));
                    return;
                  }
                  store.addPlan(t, selKey, _time);
                  setState(() => _time = '');
                },
              ),
              // 여러 날 일정을 한 번에 (대표님 11-30)
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => openSheet(context, const SplitSheet()),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(padding: const EdgeInsets.fromLTRB(10, 9, 2, 4), child: Text('${tr('여러 날 일정 붙여 넣기')}  ›', style: TextStyle(fontSize: 12, color: kSub))),
                ),
              ),
              const SizedBox(height: 8),
              // 그날 사진 줄 (네 장까지, 나머지는 +숫자 — 누르면 크게)
              if (selPhotos.isNotEmpty) ...[
                const SizedBox(height: 4),
                LayoutBuilder(builder: (context, box) {
                  final w = (box.maxWidth - 3 * 6) / 4;
                  return Row(children: [
                    for (var i = 0; i < math.min(4, selPhotos.length); i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => (i == 3 && selPhotos.length > 4) ? _allPhotos(selPhotos) : viewAtt(context, selPhotos[i]),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: SizedBox(
                            width: w,
                            height: w,
                            child: Stack(fit: StackFit.expand, children: [
                              AttImage(selPhotos[i]),
                              if (i == 3 && selPhotos.length > 4)
                                Container(
                                  color: kInk.withValues(alpha: 0.45),
                                  alignment: Alignment.center,
                                  child: Text('+${selPhotos.length - 3}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kOnInk)),
                                ),
                            ]),
                          ),
                        ),
                      ),
                    ],
                  ]);
                }),
                const SizedBox(height: 10),
              ],
              // 그날 일기 (기분 + 첫 줄, 누르면 일기)
              if (diary != null)
                InkWell(
                  onTap: () => openDiary(context, _sel),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(
                        width: 43 * fz(context),
                        child: Row(children: [
                          Text(tr('일기'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.2)),
                          if (hasMood(diary.mood)) Padding(padding: const EdgeInsets.only(left: 3), child: MoodFace(diary.mood, size: 16)),
                        ]),
                      ),
                      Expanded(child: Text(ka(diary.text.trim().isEmpty ? tr('(사진 일기)') : diary.text.trim()), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.4, color: kInk, letterSpacing: -0.3))),
                    ]),
                  ),
                ),
              if (plans.isEmpty && todos.isEmpty && memos.isEmpty && anns.isEmpty && diary == null && selPhotos.isEmpty) Empty(tr('이 날은 비어 있어요.')),

              for (final a in anns)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 43 * fz(context), child: Padding(padding: EdgeInsets.only(top: 1.5), child: Text(tr('기념일'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kRed, letterSpacing: -0.2)))),
                    Expanded(child: Text(ka(a.title), style: TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                  ]),
                ),
              for (final p in plans)
                InkWell(
                  onTap: () => openSheet(context, PlanSheet(p)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(
                        width: 43 * fz(context),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1.5),
                          child: Text(p.time.isEmpty ? tr('하루') : p.time, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kBlue, letterSpacing: -0.2)),
                        ),
                      ),
                      Expanded(child: Text(ka(p.title), style: TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                    ]),
                  ),
                ),
              // 그날 할 일 (네모를 누르면 끝냄 — 할 일 화면과 같음)
              for (final t in todos)
                ValueListenableBuilder<int>(
                  valueListenable: todoPending,
                  builder: (c, _, __) {
                    final on = todoChecked(t);
                    return InkWell(
                      onTap: () => openSheet(context, TodoSheet(t)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(
                            width: 43 * fz(context),
                            child: GestureDetector(
                              onTap: () => tapTodo(context, t),
                              behavior: HitTestBehavior.opaque,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  width: 19,
                                  height: 19,
                                  margin: const EdgeInsets.only(top: 1.5),
                                  decoration: BoxDecoration(color: on ? kInk : kField, borderRadius: BorderRadius.circular(5), border: Border.all(color: on ? kInk : kMute, width: 1)),
                                  child: on ? Icon(Icons.check_rounded, size: 13, color: kOnInk) : null,
                                ),
                              ),
                            ),
                          ),
                          Expanded(child: Text(ka(t.text), style: TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w500, color: on ? kMute : kInk, decoration: on ? TextDecoration.lineThrough : null, decorationColor: kMute, letterSpacing: -0.3))),
                        ]),
                      ),
                    );
                  },
                ),
              if (memos.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 4),
                  child: Row(children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(text: tr('이 날 적은 메모 '), style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                      TextSpan(text: '${memos.length}', style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                    ]), style: const TextStyle(fontSize: 12.5)),
                    const SizedBox(width: 10),
                    Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
                  ]),
                ),
                for (final m in memos)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 43 * fz(context), child: Padding(padding: const EdgeInsets.only(top: 1.5), child: Text(hm(m.time), style: TextStyle(fontSize: 11.5, color: kMute)))),
                      Expanded(child: Text(ka(m.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, height: 1.4, color: kSub, letterSpacing: -0.2))),
                    ]),
                  ),
              ],
            ],
          );
        },
      );
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot(this.color);
  @override
  Widget build(BuildContext context) => Container(width: 5, height: 5, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Arrow(this.icon, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(width: 32, height: 34, child: Icon(icon, size: 24, color: headInk(context))),
      );
}

/// 일정 한 개: 고치기 · 날짜·시간 바꾸기 · 지우기
class PlanSheet extends StatefulWidget {
  final Plan p;
  const PlanSheet(this.p, {super.key});
  @override
  State<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<PlanSheet> {
  late final _c = TextEditingController(text: widget.p.title);
  late String _day = widget.p.day;
  late String _time = widget.p.time;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final init = parseYmd(_day);
    final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(init.year - 5), lastDate: DateTime(init.year + 10));
    if (d == null || !mounted) return;
    setState(() => _day = ymd(d));
  }

  Future<void> _pickTime() async {
    var init = TimeOfDay.now();
    if (_time.contains(':')) {
      final s = _time.split(':');
      init = TimeOfDay(hour: int.tryParse(s[0]) ?? 9, minute: int.tryParse(s[1]) ?? 0);
    }
    final t = await showTimePicker(context: context, initialTime: init);
    if (t == null || !mounted) return;
    setState(() => _time = '${two(t.hour)}:${two(t.minute)}');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final d = parseYmd(_day);
    return SheetBody(title: tr('일정'), children: [
      Field(controller: _c, minLines: 1, maxLines: 4, hint: tr('일정')),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.calendar_today_outlined, tr('{0}월 {1}일 {2}', [d.month, d.day, wk(d)]), onTap: _pickDay),
        Act(Icons.schedule_rounded, _time.isEmpty ? tr('시간 없음') : _time, on: _time.isNotEmpty, onTap: _pickTime),
        if (_time.isNotEmpty) Act(Icons.close_rounded, tr('시간 빼기'), onTap: () => setState(() => _time = '')),
        if (store.voice && _c.text.trim().isNotEmpty && !store.lockedCfg('cal')) Act(Icons.volume_up_outlined, tr('듣기'), onTap: () => Speak.say('${tr('{0}월 {1}일 {2}', [d.month, d.day, wk(d)])}${_time.isEmpty ? '' : ', ${Speak.clock(_time)}'}, ${_c.text.trim()}')),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
          store.removePlan(p);
          Navigator.pop(context);
        }),
        const SizedBox(width: 10),
        Expanded(
          child: InkBtn(tr('저장'), onTap: () {
            final v = _c.text.trim();
            if (v.isEmpty) {
              store.removePlan(p);
            } else {
              p.title = v;
              p.day = _day;
              p.time = _time;
              store.changed();
            }
            Navigator.pop(context);
          }),
        ),
      ]),
    ]);
  }
}
