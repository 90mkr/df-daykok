// 나의 관리 (대표님 12-03) — 하루 체크리스트: 공복 몸무게 · 아침 · 점심 · 저녁 · 오운완(운동 종목·시간) + 다이어트 식단 레시피.
// 날짜는 머리의 화살표로 넘긴다(오늘보다 뒤로는 못 감). 적은 것이 있으면 체크가 저절로 채워진다.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/att.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'memo.dart' show pickPhoto;

const _meals = [('b', '아침'), ('l', '점심'), ('d', '저녁')];

/// 끼니 이름 (영어는 「아침」이 Morning 으로 번역돼 있어 따로)
String mealName(String k) => isKo ? _meals.firstWhere((m) => m.$1 == k).$2 : (k == 'b' ? 'Breakfast' : (k == 'l' ? 'Lunch' : 'Dinner'));

/// 몸무게(0.1kg 정수) → 보여 줄 글 (단위 설정에 따라 kg·lb)
String wTxt(int t) {
  final kg = t / 10;
  final v = store.careUnit == 'lb' ? kg * 2.20462 : kg;
  return v.toStringAsFixed(1);
}

/// 적은 글 → 0.1kg 정수 (못 읽으면 0)
int wParse(String s) {
  final v = double.tryParse(s.replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
  if (v <= 0) return 0;
  final kg = store.careUnit == 'lb' ? v / 2.20462 : v;
  return (kg * 10).round();
}

String get wUnit => store.careUnit;

/// 하루 체크 다섯 칸: 몸무게 · 아침 · 점심 · 저녁 · 오운완 (홈에서도 씀)
List<bool> careChecks(CareDay c) => [c.w > 0, c.ate('b'), c.ate('l'), c.ate('d'), c.ex.isNotEmpty];

/// 「걷기 30」「스쿼트 100개 20분」「수영 1시간」 → (종목, 분). 끝의 숫자를 분으로 읽는다.
(String, int) parseEx(String raw) {
  var t = raw.trim();
  var min = 0;
  final h = RegExp(r'(\d+(?:\.\d+)?)\s*(시간|h|hr|hrs|hour|hours)\s*$', caseSensitive: false).firstMatch(t);
  if (h != null) {
    min = ((double.tryParse(h.group(1)!) ?? 0) * 60).round();
    t = t.substring(0, h.start).trim();
  }
  final m = RegExp(r'(\d+)\s*(분|m|min|mins|minutes?)?\s*$', caseSensitive: false).firstMatch(t);
  if (m != null && m.start > 0) {
    min += int.parse(m.group(1)!);
    t = t.substring(0, m.start).trim();
  }
  return (t.isEmpty ? raw.trim() : t, min);
}

String minTxt(int m) => m <= 0 ? '' : (m >= 60 ? (m % 60 == 0 ? tr('{0}시간', [m ~/ 60]) : tr('{0}시간 {1}분', [m ~/ 60, m % 60])) : tr('{0}분', [m]));

class CarePage extends StatefulWidget {
  const CarePage({super.key});
  @override
  State<CarePage> createState() => _CarePageState();
}

class _CarePageState extends State<CarePage> {
  late DateTime _day = dayOnly(DateTime.now());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final day = ymd(_day);
          final isToday = day == ymd(now);
          final c = store.cares[day] ?? CareDay(day: day);
          final checks = careChecks(c);
          final done = checks.where((e) => e).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('나의 관리'), thin: dayLabel(_day, now), right: Row(mainAxisSize: MainAxisSize.min, children: [
                _Arrow(Icons.chevron_left_rounded, () => setState(() => _day = _day.subtract(const Duration(days: 1)))),
                _Arrow(Icons.chevron_right_rounded, isToday ? null : () => setState(() => _day = _day.add(const Duration(days: 1)))),
                _Arrow(Icons.settings_outlined, () => openSheet(context, const _CareSetSheet()), size: 21),
              ])),
              const SizedBox(height: 20),
              // ── 오늘 체크 (적으면 저절로 채워짐)
              _Box(children: [
                Row(children: [
                  SecLabel(isToday ? tr('오늘 체크') : tr('이날 체크'), size: 13),
                  const Spacer(),
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '$done', style: TextStyle(fontWeight: FontWeight.w700, color: done == 5 ? kBlue : kInk)),
                    TextSpan(text: ' / 5', style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                  ]), style: const TextStyle(fontSize: 13)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  for (final (i, label) in (isKo ? ['몸무게', '아침', '점심', '저녁', '오운완'] : ['Weight', 'Bkfst', 'Lunch', 'Dinner', 'Workout']).indexed)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == 0) openSheet(context, _WeightSheet(day));
                          if (i >= 1 && i <= 3) openSheet(context, _MealSheet(day, _meals[i - 1].$1));
                          if (i == 4) toast(context, tr('아래 오운완 칸에 「걷기 30」처럼 적어 주세요'));
                        },
                        child: Column(children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(color: checks[i] ? kInk : kField, shape: BoxShape.circle, border: Border.all(color: checks[i] ? kInk : kMute, width: 1)),
                            child: checks[i] ? Icon(Icons.check_rounded, size: 16, color: kOnInk) : null,
                          ),
                          const SizedBox(height: 6),
                          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, letterSpacing: -0.3, fontWeight: checks[i] ? FontWeight.w600 : FontWeight.w400, color: checks[i] ? kInk : kSub)),
                        ]),
                      ),
                    ),
                ]),
              ]),
              // ── 몸무게
              Sec(tr('공복 몸무게'), thin: store.careGoal > 0 ? tr('목표 {0}{1}', [wTxt(store.careGoal), wUnit]) : '', more: store.careGoal > 0 ? null : tr('목표 정하기'), onMore: () => openSheet(context, const _CareSetSheet())),
              _WeightPart(day: day, c: c),
              // ── 삼시세끼
              Sec(tr('삼시세끼'), thin: tr('아침 · 점심 · 저녁')),
              for (final (k, _) in _meals) _MealRow(day: day, k: k, name: mealName(k), text: c.meal(k), photo: c.ph[k] ?? ''),
              // ── 오운완
              Sec(tr('오운완'), thin: _exThin(c, day)),
              const SizedBox(height: 8),
              QuickInput(
                hint: tr('예: 걷기 30'),
                onSubmit: (t) {
                  final p = parseEx(t);
                  store.careOf(day).ex.add(CareEx(id: store.newId(), name: p.$1, min: p.$2));
                  store.changed();
                },
              ),
              // 자주 한 운동: 누르면 바로 (시간은 지난번 그대로)
              if (store.exOften(day).isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 34,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final n in store.exOften(day))
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: GestureDetector(
                          onTap: () {
                            store.careOf(day).ex.add(CareEx(id: store.newId(), name: n, min: _lastMin(n)));
                            store.changed();
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 13),
                            decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(17), border: Border.all(color: kLineDark, width: 1)),
                            child: Text('+ $n${_lastMin(n) > 0 ? ' ${minTxt(_lastMin(n))}' : ''}', style: TextStyle(fontSize: 12.5, color: kInk, letterSpacing: -0.2)),
                          ),
                        ),
                      ),
                  ]),
                ),
              ],
              const SizedBox(height: 4),
              for (final e in c.ex) _ExRow(day: day, e: e),
              // ── 다이어트 레시피
              Sec(tr('다이어트 레시피'), thin: store.recipes.isEmpty ? '' : tr('{0}개', [store.recipes.length]), more: tr('추가'), onMore: () => openSheet(context, const RecipeSheet())),
              if (store.recipes.isEmpty) Empty(tr('자주 해 먹는 다이어트 식단을 적어 두세요.\n식단을 적을 때 눌러서 바로 넣을 수 있어요.')),
              for (final r in [...store.recipes]..sort((a, b) => b.at.compareTo(a.at))) _RecipeRow(r),
            ],
          );
        },
      );

  String _exThin(CareDay c, String day) {
    final s = store.exStreak(day);
    return [
      if (c.exMin > 0) tr('오늘 {0}', [minTxt(c.exMin)]),
      if (s >= 2) tr('연속 {0}일', [s]),
    ].join(' · ');
  }

  /// 그 운동을 지난번에 몇 분 했나
  int _lastMin(String name) {
    final days = store.cares.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final d in days) {
      for (final e in store.cares[d]!.ex.reversed) {
        if (e.name == name && e.min > 0) return e.min;
      }
    }
    return 0;
  }
}

/// 홈에 놓는 오늘 체크 한 줄 (몸무게 숫자는 남이 볼 수 있는 화면이라 보이지 않음 — 체크만)
class CareTodayRow extends StatelessWidget {
  const CareTodayRow({super.key});
  @override
  Widget build(BuildContext context) {
    final c = store.cares[ymd(DateTime.now())] ?? CareDay(day: '');
    final checks = careChecks(c);
    final names = isKo ? ['몸무게', '아침', '점심', '저녁', '오운완'] : ['Weight', 'Bkfst', 'Lunch', 'Dinner', 'Workout'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
      child: Row(children: [
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Column(children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: checks[i] ? kInk : kField, shape: BoxShape.circle, border: Border.all(color: checks[i] ? kInk : kMute, width: 1)),
                child: checks[i] ? Icon(Icons.check_rounded, size: 14, color: kOnInk) : null,
              ),
              const SizedBox(height: 5),
              Text(names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, letterSpacing: -0.3, fontWeight: checks[i] ? FontWeight.w600 : FontWeight.w400, color: checks[i] ? kInk : kSub)),
            ]),
          ),
      ]),
    );
  }
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  const _Arrow(this.icon, this.onTap, {this.size = 24});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(width: 32, height: 34, child: Icon(icon, size: size, color: onTap == null ? headSub(context).withValues(alpha: 0.45) : headInk(context))),
      );
}

/// 상자 (홈 묶음 상자와 같은 모양)
class _Box extends StatelessWidget {
  final List<Widget> children;
  const _Box({required this.children});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1), boxShadow: kShadow),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children),
      );
}

// ── 몸무게: 큰 숫자 + 목표까지 · 처음보다 + 30번 치 줄 그림
class _WeightPart extends StatelessWidget {
  final String day;
  final CareDay c;
  const _WeightPart({required this.day, required this.c});
  @override
  Widget build(BuildContext context) {
    final all = store.weighed;
    final upto = all.where((e) => e.day.compareTo(day) <= 0).toList();
    final cur = c.w > 0 ? c.w : (upto.isEmpty ? 0 : upto.last.w);
    final first = all.isEmpty ? 0 : all.first.w;
    final goal = store.careGoal;
    Widget small(String label, String value, Color col) => Text.rich(TextSpan(children: [
          TextSpan(text: label, style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
          TextSpan(text: value, style: TextStyle(fontWeight: FontWeight.w600, color: col)),
        ]), style: const TextStyle(fontSize: 12.5));
    String signed(int t) => '${t > 0 ? '+' : (t < 0 ? '-' : '')}${wTxt(t.abs())}$wUnit';
    return GestureDetector(
      onTap: () => openSheet(context, _WeightSheet(day)),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (c.w == 0)
            Row(children: [
              Expanded(
                child: Text(ka(cur > 0 ? tr('이날은 아직 안 쟀어요 · 마지막 {0}{1}', [wTxt(cur), wUnit]) : tr('아침에 일어나 빈속에 잰 몸무게를 적어 보세요')),
                    style: TextStyle(fontSize: 13, height: 1.4, color: kMute, fontWeight: FontWeight.w300)),
              ),
              const SizedBox(width: 10),
              Act(Icons.edit_outlined, tr('적기'), onTap: () => openSheet(context, _WeightSheet(day))),
            ])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: wTxt(c.w), style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1.6, color: kInk)),
                  TextSpan(text: ' $wUnit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w300, color: kSub)),
                ]),
                textScaler: TextScaler.noScaling,
                style: const TextStyle(height: 1.1),
              ),
              const Spacer(),
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Act(Icons.edit_outlined, tr('고치기'), onTap: () => openSheet(context, _WeightSheet(day)))),
            ]),
          if (cur > 0) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 16, runSpacing: 4, children: [
              if (goal > 0) small(tr('목표까지 '), cur > goal ? '${wTxt(cur - goal)}$wUnit' : tr('달성!'), cur > goal ? kInk : kBlue),
              if (first > 0 && all.length >= 2) small(tr('처음보다 '), signed(cur - first), cur <= first ? kBlue : kRed),
              if (upto.length >= 2 && c.w > 0) small(tr('지난번보다 '), signed(c.w - upto[upto.length - 2].w), c.w <= upto[upto.length - 2].w ? kBlue : kRed),
            ]),
          ],
          if (all.length >= 2) ...[
            const SizedBox(height: 12),
            SizedBox(height: 74, width: double.infinity, child: CustomPaint(painter: _WeightLine([for (final e in all.length > 30 ? all.sublist(all.length - 30) : all) e.w], goal, kInk, kBlue, kLine))),
          ],
        ]),
      ),
    );
  }
}

class _WeightLine extends CustomPainter {
  final List<int> v;
  final int goal;
  final Color ink, accent, line;
  _WeightLine(this.v, this.goal, this.ink, this.accent, this.line);
  @override
  void paint(Canvas canvas, Size s) {
    var lo = v.reduce(math.min);
    var hi = v.reduce(math.max);
    if (goal > 0 && goal >= lo - 30) lo = math.min(lo, goal);
    if (goal > 0 && goal <= hi + 30) hi = math.max(hi, goal);
    if (hi - lo < 10) {
      hi += 5;
      lo -= 5;
    }
    double y(int w) => 6 + (s.height - 12) * (1 - (w - lo) / (hi - lo));
    final base = Paint()
      ..color = line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, s.height - 0.5), Offset(s.width, s.height - 0.5), base);
    // 목표 선 (점선)
    if (goal > 0 && goal >= lo && goal <= hi) {
      final gp = Paint()
        ..color = accent.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      for (double x = 0; x < s.width; x += 7) {
        canvas.drawLine(Offset(x, y(goal)), Offset(math.min(x + 3.5, s.width), y(goal)), gp);
      }
    }
    final dx = v.length == 1 ? 0.0 : (s.width - 8) / (v.length - 1);
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final p = Offset(4 + dx * i, y(v[i]));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeJoin = StrokeJoin.round);
    final last = Offset(4 + dx * (v.length - 1), y(v.last));
    canvas.drawCircle(last, 3.2, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_WeightLine o) => o.v != v || o.goal != goal || o.ink != ink;
}

class _WeightSheet extends StatefulWidget {
  final String day;
  const _WeightSheet(this.day);
  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  late final _c = TextEditingController(text: (store.cares[widget.day]?.w ?? 0) > 0 ? wTxt(store.cares[widget.day]!.w) : '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = _c.text.trim();
    final w = v.isEmpty ? 0 : wParse(v);
    if (v.isNotEmpty && (w < 100 || w > 4000)) {
      toast(context, tr('몸무게를 숫자로 적어 주세요 (예: 68.4)'));
      return;
    }
    store.careOf(widget.day).w = w;
    store.changed();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SheetBody(title: tr('공복 몸무게'), thin: '${dayLabel(parseYmd(widget.day), DateTime.now())} · $wUnit', children: [
        Field(controller: _c, hint: tr('예: 68.4'), autofocus: true, number: true, bold: true),
        const SizedBox(height: 8),
        Text(tr('아침에 일어나 화장실 다녀온 뒤, 먹기 전에 재면 매일 비교하기 좋아요.'), style: TextStyle(fontSize: 12, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
        const SizedBox(height: 16),
        Row(children: [
          if ((store.cares[widget.day]?.w ?? 0) > 0) ...[
            InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
              store.careOf(widget.day).w = 0;
              store.changed();
              Navigator.pop(context);
            }),
            const SizedBox(width: 10),
          ],
          Expanded(child: InkBtn(tr('저장'), onTap: _save)),
        ]),
      ]);
}

// ── 식단 한 줄
class _MealRow extends StatelessWidget {
  final String day, k, name, text, photo;
  const _MealRow({required this.day, required this.k, required this.name, required this.text, this.photo = ''});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openSheet(context, _MealSheet(day, k)),
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: isKo ? 52 : 84, child: Text(name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: text.isEmpty ? kMute : kSecInk, height: 1.45))),
            Expanded(
              child: Text(text.isEmpty ? (photo.isEmpty ? tr('무엇을 먹었나요?') : tr('사진으로 남김')) : ka(text),
                  maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, height: 1.35, letterSpacing: -0.3, color: text.isEmpty ? kMute : kInk, fontWeight: text.isEmpty ? FontWeight.w300 : FontWeight.w500)),
            ),
            if (photo.isNotEmpty)
              GestureDetector(
                onTap: () => viewAtt(context, photo),
                child: Container(
                  width: 46,
                  height: 46,
                  margin: const EdgeInsets.only(left: 10),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
                  child: AttImage(photo),
                ),
              )
            else
              Padding(padding: const EdgeInsets.only(left: 8, top: 1), child: Icon(text.isEmpty ? Icons.add_rounded : Icons.more_horiz_rounded, size: 19, color: kMute)),
          ]),
        ),
      );
}

class _MealSheet extends StatefulWidget {
  final String day, k;
  const _MealSheet(this.day, this.k);
  @override
  State<_MealSheet> createState() => _MealSheetState();
}

class _MealSheetState extends State<_MealSheet> {
  late final _c = TextEditingController(text: store.cares[widget.day]?.meal(widget.k) ?? '');
  late final String _old = store.cares[widget.day]?.ph[widget.k] ?? ''; // 처음 붙어 있던 사진
  late String _ph = _old; // 지금 보이는 사진 (저장 전)
  bool _saved = false;

  @override
  void dispose() {
    // 저장하지 않고 닫으면 새로 고른 사진은 버린다
    if (!_saved && _ph.isNotEmpty && _ph != _old) dropAtt(_ph);
    _c.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    final b = await pickPhoto(context);
    if (b == null) return;
    final id = await putAtt(b, 'p');
    if (!mounted) return;
    if (id == null) {
      toast(context, tr('사진을 저장하지 못했어요'));
      return;
    }
    if (_ph.isNotEmpty && _ph != _old) dropAtt(_ph);
    setState(() => _ph = id);
  }

  void _put(String v, String ph) {
    final c = store.careOf(widget.day);
    c.setMeal(widget.k, v.trim());
    if (ph.isEmpty) {
      c.ph.remove(widget.k);
    } else {
      c.ph[widget.k] = ph;
    }
    if (_old.isNotEmpty && _old != ph) dropAtt(_old);
    if (ph != _ph && _ph.isNotEmpty && _ph != _old) dropAtt(_ph);
    _saved = true;
    store.changed();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final name = mealName(widget.k);
    final had = (store.cares[widget.day]?.meal(widget.k) ?? '').isNotEmpty || _old.isNotEmpty;
    return SheetBody(title: name, thin: dayLabel(parseYmd(widget.day), DateTime.now()), children: [
      Field(controller: _c, hint: tr('예: 현미밥 반 공기, 닭가슴살 샐러드'), autofocus: _ph.isEmpty, minLines: 2, maxLines: 5),
      const SizedBox(height: 10),
      // 식단 사진 (끼니마다 한 장)
      if (_ph.isEmpty)
        Align(alignment: Alignment.centerLeft, child: Act(Icons.photo_camera_outlined, tr('사진 붙이기'), onTap: _photo))
      else
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          GestureDetector(
            onTap: () => viewAtt(context, _ph),
            child: Container(
              width: 92,
              height: 92,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: kLineDark, width: 1)),
              child: AttImage(_ph),
            ),
          ),
          const SizedBox(width: 10),
          Act(Icons.photo_camera_outlined, tr('바꾸기'), onTap: _photo),
          const SizedBox(width: 8),
          Act(Icons.close_rounded, tr('빼기'), onTap: () {
            if (_ph != _old) dropAtt(_ph);
            setState(() => _ph = '');
          }),
        ]),
      if (store.recipes.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text(tr('레시피에서 넣기'), style: TextStyle(fontSize: 11.5, color: kSub, fontWeight: FontWeight.w300)),
        const SizedBox(height: 6),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (final r in store.recipes)
            GestureDetector(
              onTap: () {
                final t = _c.text.trim();
                final v = t.isEmpty ? r.title : '$t, ${r.title}';
                _c.value = TextEditingValue(text: v, selection: TextSelection.collapsed(offset: v.length));
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(17), border: Border.all(color: kLineDark, width: 1)),
                child: Text('+ ${r.title}', style: TextStyle(fontSize: 12.5, color: kInk, letterSpacing: -0.2)),
              ),
            ),
        ]),
      ],
      const SizedBox(height: 16),
      Row(children: [
        if (had) ...[
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () async {
            if (!await confirm(context, tr('이 끼니에 적은 것을 지울까요?'))) return;
            _put('', '');
          }),
          const SizedBox(width: 10),
        ],
        Expanded(child: InkBtn(tr('저장'), onTap: () => _put(_c.text, _ph))),
      ]),
    ]);
  }
}

// ── 운동 한 줄
class _ExRow extends StatelessWidget {
  final String day;
  final CareEx e;
  const _ExRow({required this.day, required this.e});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openSheet(context, _ExSheet(day, e)),
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(children: [
            Icon(Icons.check_rounded, size: 18, color: kBlue),
            const SizedBox(width: 10),
            Expanded(child: Text(ka(e.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
            if (e.min > 0) Text(minTxt(e.min), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.2)),
            Padding(padding: const EdgeInsets.only(left: 10), child: Icon(Icons.more_horiz_rounded, size: 19, color: kMute)),
          ]),
        ),
      );
}

class _ExSheet extends StatefulWidget {
  final String day;
  final CareEx e;
  const _ExSheet(this.day, this.e);
  @override
  State<_ExSheet> createState() => _ExSheetState();
}

class _ExSheetState extends State<_ExSheet> {
  late final _n = TextEditingController(text: widget.e.name);
  late final _m = TextEditingController(text: widget.e.min > 0 ? '${widget.e.min}' : '');

  @override
  void dispose() {
    _n.dispose();
    _m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SheetBody(title: tr('오운완'), thin: dayLabel(parseYmd(widget.day), DateTime.now()), children: [
        Field(controller: _n, hint: tr('운동 종목'), autofocus: true),
        const SizedBox(height: 10),
        Row(children: [
          SizedBox(width: 110, child: Field(controller: _m, hint: tr('시간'), number: true)),
          const SizedBox(width: 10),
          Text(tr('분'), style: TextStyle(fontSize: 14, color: kSub)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
            store.careOf(widget.day).ex.remove(widget.e);
            store.changed();
            Navigator.pop(context);
          }),
          const SizedBox(width: 10),
          Expanded(
            child: InkBtn(tr('저장'), onTap: () {
              final n = _n.text.trim();
              if (n.isEmpty) {
                store.careOf(widget.day).ex.remove(widget.e);
              } else {
                widget.e.name = n;
                widget.e.min = int.tryParse(_m.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              }
              store.changed();
              Navigator.pop(context);
            }),
          ),
        ]),
      ]);
}

// ── 레시피
class _RecipeRow extends StatelessWidget {
  final Recipe r;
  const _RecipeRow(this.r);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openSheet(context, RecipeSheet(r: r)),
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 2, right: 11), child: Icon(Icons.restaurant_menu_rounded, size: 18, color: kSub)),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ka(r.title), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.3, height: 1.3)),
                if (r.body.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(ka(r.body.trim().replaceAll('\n', ' · ')), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kSub, fontWeight: FontWeight.w300, height: 1.4)),
                ],
              ]),
            ),
          ]),
        ),
      );
}

class RecipeSheet extends StatefulWidget {
  final Recipe? r;
  const RecipeSheet({super.key, this.r});
  @override
  State<RecipeSheet> createState() => _RecipeSheetState();
}

class _RecipeSheetState extends State<RecipeSheet> {
  late final _t = TextEditingController(text: widget.r?.title ?? '');
  late final _b = TextEditingController(text: widget.r?.body ?? '');

  @override
  void dispose() {
    _t.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SheetBody(title: tr('다이어트 레시피'), thin: widget.r == null ? tr('새로 적기') : null, children: [
        Field(controller: _t, hint: tr('이름 (예: 두부 달걀 볶음)'), autofocus: widget.r == null, bold: true),
        const SizedBox(height: 10),
        Field(controller: _b, hint: tr('재료\n만드는 법'), minLines: 6, maxLines: 14),
        const SizedBox(height: 16),
        Row(children: [
          if (widget.r != null) ...[
            InkBtn(tr('지우기'), line: true, color: kRed, onTap: () async {
              if (!await confirm(context, tr('이 레시피를 지울까요?'))) return;
              store.removeRecipe(widget.r!);
              if (context.mounted) Navigator.pop(context);
            }),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: InkBtn(tr('저장'), onTap: () {
              final t = _t.text.trim();
              if (t.isEmpty) {
                toast(context, tr('이름을 적어 주세요'));
                return;
              }
              final r = widget.r;
              if (r == null) {
                store.addRecipe(Recipe(id: store.newId(), title: t, body: _b.text.trim(), at: DateTime.now().millisecondsSinceEpoch));
              } else {
                r.title = t;
                r.body = _b.text.trim();
                store.changed();
              }
              Navigator.pop(context);
            }),
          ),
        ]),
      ]);
}

// ── 나의 관리 설정: 목표 몸무게 · 단위
class _CareSetSheet extends StatefulWidget {
  const _CareSetSheet();
  @override
  State<_CareSetSheet> createState() => _CareSetSheetState();
}

class _CareSetSheetState extends State<_CareSetSheet> {
  late final _g = TextEditingController(text: store.careGoal > 0 ? wTxt(store.careGoal) : '');

  @override
  void dispose() {
    _g.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) => SheetBody(title: tr('나의 관리 설정'), children: [
          Text(tr('단위'), style: TextStyle(fontSize: 12, color: kSub)),
          const SizedBox(height: 6),
          Row(children: [
            for (final u in const ['kg', 'lb']) ...[
              Act(Icons.monitor_weight_outlined, u, on: store.careUnit == u, onTap: () {
                if (store.careUnit == u) return;
                final g = wParse(_g.text);
                store.setCareSet(unit: u);
                _g.text = g > 0 ? wTxt(g) : '';
              }),
              const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 16),
          Text(tr('목표 몸무게 ({0})', [store.careUnit]), style: TextStyle(fontSize: 12, color: kSub)),
          const SizedBox(height: 6),
          Field(controller: _g, hint: tr('예: 65'), number: true, bold: true),
          const SizedBox(height: 18),
          // 아침 몸무게 알림 (잰 날은 오지 않음)
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('아침 몸무게 알림'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3)),
                const SizedBox(height: 2),
                Text(tr('그날 몸무게를 적었으면 오지 않아요'), style: TextStyle(fontSize: 11.5, color: kMute, fontWeight: FontWeight.w300)),
              ]),
            ),
            if (store.careRemind)
              GestureDetector(
                onTap: () async {
                  final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: store.careRemindAt ~/ 60, minute: store.careRemindAt % 60), helpText: tr('몇 시에 알릴까요?'));
                  if (t != null) store.setCareSet(remindAt: t.hour * 60 + t.minute);
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
                  decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(8)),
                  child: Text('${two(store.careRemindAt ~/ 60)}:${two(store.careRemindAt % 60)}', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kSecInk)),
                ),
              ),
            Toggle(on: store.careRemind, onTap: () => store.setCareSet(remind: !store.careRemind)),
          ]),
          const SizedBox(height: 18),
          InkBtn(tr('저장'), onTap: () {
            final v = _g.text.trim();
            final g = v.isEmpty ? 0 : wParse(v);
            if (v.isNotEmpty && (g < 100 || g > 4000)) {
              toast(context, tr('몸무게를 숫자로 적어 주세요 (예: 68.4)'));
              return;
            }
            store.setCareSet(goal: g);
            Navigator.pop(context);
          }),
        ]),
      );
}
