// 할 일 — 적고, 누르면 끝. 끝낸 일은 아래로 접어 둔다.
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class TodoPage extends StatefulWidget {
  const TodoPage({super.key});
  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  bool _showDone = false;
  String _day = ''; // 적는 칸 아래에서 고른 날 ('' = 날짜 없이 — 기본)

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: _day.isEmpty ? now : DateTime.parse(_day), firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 5), helpText: tr('할 날 고르기'));
    if (d != null && mounted) setState(() => _day = ymd(d));
  }

  /// 적는 칸 아래 작은 단추: 오늘 · 내일 · 달력 (누르면 켜지고 한 번 더 누르면 꺼짐, 보내면 다시 꺼짐)
  Widget _dayChips() {
    final now = DateTime.now();
    final today = ymd(now), tomorrow = ymd(now.add(const Duration(days: 1)));
    final picked = _day.isNotEmpty && _day != today && _day != tomorrow;
    Widget chip(String label, bool on, VoidCallback tap, {IconData? icon}) => GestureDetector(
          onTap: tap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 30,
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: on ? kInk : kField, borderRadius: BorderRadius.circular(15), border: Border.all(color: on ? kInk : kLineDark, width: 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 14, color: on ? kOnInk : kSub), const SizedBox(width: 4)],
              Text(label, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: on ? FontWeight.w600 : FontWeight.w400, color: on ? kOnInk : kInk)),
            ]),
          ),
        );
    return Row(children: [
      chip(tr('오늘'), _day == today, () => setState(() => _day = _day == today ? '' : today)),
      chip(tr('내일'), _day == tomorrow, () => setState(() => _day = _day == tomorrow ? '' : tomorrow)),
      chip(picked ? todoDayLabel(_day) : tr('달력'), picked, () => picked ? setState(() => _day = '') : _pickDay(), icon: Icons.calendar_today_outlined),
      const Spacer(),
      if (_day.isEmpty) Text(tr('날짜 없이 적어도 돼요'), style: TextStyle(fontSize: 11, color: kMute)),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, todoPending]),
        builder: (ctx, _) {
          // 날짜 있는 일 먼저(가까운 날부터), 날짜 없는 일은 뒤에 적은 순
          final open = store.todos.where((t) => !t.done).toList()
            ..sort((a, b) {
              if (a.day.isNotEmpty && b.day.isNotEmpty) return a.day == b.day ? b.at.compareTo(a.at) : a.day.compareTo(b.day);
              if (a.day.isNotEmpty) return -1;
              if (b.day.isNotEmpty) return 1;
              return b.at.compareTo(a.at);
            });
          final todayKey = ymd(DateTime.now());
          final late = open.where((t) => t.day.isNotEmpty && t.day.compareTo(todayKey) < 0).toList();
          final done = store.todos.where((t) => t.done).toList()..sort((a, b) => b.doneAt.compareTo(a.doneAt));
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('할 일'), thin: open.isEmpty ? tr('모두 끝냈어요') : tr('{0}개 남음', [open.length])),
              const SizedBox(height: 22),
              // 대표님 12-13: 기본은 적고 보내면 끝(날짜 없음). 원하는 사람만 아래 단추로 날짜를 붙임 → 달력에도 나옴
              QuickInput(
                hint: tr('할 일 적기'),
                onSubmit: (t) {
                  // 단추를 안 눌렀으면 글 앞의 날짜를 읽음: 「내일 은행」「15일 견적서」「12월 15일 …」「12/15 …」
                  if (_day.isEmpty) {
                    final r = readTodoDay(t, DateTime.now());
                    if (r != null) {
                      store.addTodo(r.$2, r.$1);
                      toast(context, tr('{0}로 넣었어요', [todoDayLabel(r.$1, full: true)]));
                      return;
                    }
                  }
                  store.addTodo(t, _day);
                  if (_day.isNotEmpty) setState(() => _day = '');
                },
              ),
              const SizedBox(height: 8),
              _dayChips(),
              const SizedBox(height: 10),
              // 밀린 일: 날짜가 지났는데 안 한 일 — 위에 빨갛게 따로
              if (late.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: Row(children: [
                    Text(tr('밀린 일 {0}', [late.length]), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kRed)),
                    const SizedBox(width: 10),
                    Expanded(child: Divider(height: 1, thickness: 1, color: kRed.withValues(alpha: 0.25))),
                  ]),
                ),
                for (final t in late) _TodoRow(t),
                const SizedBox(height: 10),
              ],
              if (open.isEmpty && late.isEmpty && done.isEmpty) Empty(tr('할 일이 없어요.\n위 칸에 적으면 여기에 쌓입니다.')),
              for (final t in open.where((t) => !late.contains(t))) _TodoRow(t),
              if (done.isNotEmpty) ...[
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () => setState(() => _showDone = !_showDone),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(text: tr('끝낸 일 '), style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                        TextSpan(text: '${done.length}', style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                      ]), style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(width: 4),
                      Icon(_showDone ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 18, color: kSub),
                      const SizedBox(width: 8),
                      Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
                    ]),
                  ),
                ),
                if (_showDone) for (final t in done) _TodoRow(t),
              ],
            ],
          );
        },
      );
}

/// 끝냄으로 누른 뒤 목록에서 빠지기 전까지 기다리는 것 (id → 타이머).
/// 누르면 바로 체크·줄긋기만 되고 1.5초 뒤에 빠진다 — 그 사이 한 번 더 누르면 취소 (대표님 11-30: 잘못 눌러도 사라져 버림)
final _pending = <String, Timer>{};
final todoPending = ValueNotifier<int>(0);
bool todoChecked(Todo t) => t.done || _pending.containsKey(t.id);

void tapTodo(BuildContext context, Todo t) {
  final m = ScaffoldMessenger.maybeOf(context);
  // 이미 끝낸 일은 바로 되살린다
  if (t.done) {
    store.toggleTodo(t);
    return;
  }
  // 빠지기 전에 한 번 더 누르면 취소
  final old = _pending.remove(t.id);
  if (old != null) {
    old.cancel();
    todoPending.value++;
    return;
  }
  _pending[t.id] = Timer(const Duration(milliseconds: 1500), () {
    _pending.remove(t.id);
    todoPending.value++;
    if (t.done) return;
    store.toggleTodo(t);
    // 빠진 뒤에도 4초 동안 「되돌리기」
    if (m == null) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      content: Text(tr('끝냈어요 · {0}', [t.text]), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Pretendard', fontSize: 13.5, color: kOnInk)),
      duration: const Duration(seconds: 4),
      margin: const EdgeInsets.fromLTRB(20, 0, 70, 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      action: SnackBarAction(
        label: tr('되돌리기'),
        textColor: kOnInk,
        onPressed: () {
          if (t.done) store.toggleTodo(t);
        },
      ),
    ));
  });
  todoPending.value++;
}

class _TodoRow extends StatelessWidget {
  final Todo t;
  const _TodoRow(this.t);
  @override
  Widget build(BuildContext context) {
    final on = todoChecked(t);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: () => tapTodo(context, t),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 14, 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: on ? kInk : kField,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: on ? kInk : kMute, width: 1),
              ),
              child: on ? Icon(Icons.check_rounded, size: 15, color: kOnInk) : null,
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => openSheet(context, TodoSheet(t)),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: ka(t.text)),
                  if (t.day.isNotEmpty) TextSpan(text: '  ${todoDayLabel(t.day)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, decoration: TextDecoration.none, color: !on && t.day.compareTo(ymd(DateTime.now())) < 0 ? kRed : kBlue)),
                ]),
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  letterSpacing: -0.3,
                  fontWeight: on ? FontWeight.w400 : FontWeight.w500,
                  color: on ? kMute : kInk,
                  decoration: on ? TextDecoration.lineThrough : null,
                  decorationColor: kMute,
                ),
              ),
            ),
          ),
        ),
      ]);
  }
}

class TodoSheet extends StatefulWidget {
  final Todo t;
  const TodoSheet(this.t, {super.key});
  @override
  State<TodoSheet> createState() => _TodoSheetState();
}

class _TodoSheetState extends State<TodoSheet> {
  late final _c = TextEditingController(text: widget.t.text);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return SheetBody(title: tr('할 일'), thin: t.done ? tr('끝낸 일') : null, children: [
      Field(controller: _c, minLines: 1, maxLines: 4, hint: tr('할 일')),
      const SizedBox(height: 6),
      InkWell(
        onTap: () async {
          final d = await pickTodoDay(context, _c.text.trim());
          if (d == null) return;
          setState(() => t.day = d);
          store.changed();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          child: Row(children: [
            Icon(Icons.calendar_today_outlined, size: 19, color: kInk),
            const SizedBox(width: 10),
            Text(tr('할 날'), style: TextStyle(fontSize: 14.5, color: kInk)),
            const Spacer(),
            Text(t.day.isEmpty ? tr('날짜 없음') : todoDayLabel(t.day, full: true), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: kBlue)),
            Icon(Icons.chevron_right_rounded, size: 20, color: kMute),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
          store.removeTodo(t);
          Navigator.pop(context);
        }),
        const SizedBox(width: 10),
        Expanded(
          child: InkBtn(tr('저장'), onTap: () {
            final v = _c.text.trim();
            if (v.isEmpty) {
              store.removeTodo(t);
            } else {
              t.text = v;
              store.changed();
            }
            Navigator.pop(context);
          }),
        ),
      ]),
    ]);
  }
}


/// 할 날 꼬리표: 오늘 · 내일 · 어제 · 12.20 (full 이면 요일까지)
String todoDayLabel(String day, {bool full = false}) {
  final d = DateTime.tryParse(day);
  if (d == null) return '';
  final now = DateTime.now();
  final diff = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  final base = diff == 0 ? tr('오늘') : diff == 1 ? tr('내일') : diff == -1 ? tr('어제') : '${d.month}.${d.day}';
  if (!full) return base;
  return diff.abs() <= 1 ? '$base ${d.month}.${d.day} ${wk(d)}' : '${d.month}.${d.day} ${wk(d)}';
}

/// 언제 할 일인지 고르기 — 오늘 · 내일 · 날짜 고르기 · 날짜 없이. 닫으면 null(넣지 않음)
Future<String?> pickTodoDay(BuildContext context, String text) async {
  final now = DateTime.now();
  final r = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: kPaper,
    barrierColor: const Color(0x331B2437),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (c) {
      Widget opt(IconData i, String label, String sub, String v) => InkWell(
            onTap: () => Navigator.pop(c, v),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(children: [
                Icon(i, size: 22, color: kInk),
                const SizedBox(width: 14),
                Text(label, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: kInk)),
                const SizedBox(width: 8),
                Text(sub, style: TextStyle(fontSize: 13, color: kSub)),
              ]),
            ),
          );
      final tm = now.add(const Duration(days: 1));
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
              child: Text(tr('언제 할 일인가요?'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
            ),
            if (text.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: kSub))),
            opt(Icons.today_outlined, tr('오늘'), '${now.month}.${now.day} ${wk(now)}', 'today'),
            opt(Icons.wb_twilight_rounded, tr('내일'), '${tm.month}.${tm.day} ${wk(tm)}', 'tomorrow'),
            opt(Icons.calendar_month_outlined, tr('날짜 고르기'), '', 'pick'),
            opt(Icons.remove_circle_outline_rounded, tr('날짜 없이'), tr('달력에는 나오지 않아요'), 'none'),
          ]),
        ),
      );
    },
  );
  if (r == null) return null;
  switch (r) {
    case 'today':
      return ymd(now);
    case 'tomorrow':
      return ymd(now.add(const Duration(days: 1)));
    case 'none':
      return '';
  }
  if (!context.mounted) return null;
  final d = await showDatePicker(context: context, initialDate: now, firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 5), helpText: tr('할 날 고르기'));
  return d == null ? null : ymd(d);
}


/// 할 일 글 맨 앞의 날짜 읽기 → (날짜, 나머지 글). 없으면 null.
/// 오늘 · 내일 · 모레 · 15일 · 12월 15일 · 12/15 (지난 날이면 다음 달/해로)
(String, String)? readTodoDay(String text, DateTime now) {
  final t = text.trim();
  final base = DateTime(now.year, now.month, now.day);
  (String, String)? hit(DateTime d, int len) {
    final rest = t.substring(len).trim();
    if (rest.isEmpty) return null; // 날짜만 적은 것은 그냥 글로
    return (ymd(d), rest);
  }

  for (final w in const [('오늘', 0), ('내일', 1), ('모레', 2)]) {
    if (t.startsWith('${w.$1} ')) return hit(base.add(Duration(days: w.$2)), w.$1.length);
  }
  var m = RegExp(r'^(\d{1,2})월\s*(\d{1,2})일\s').firstMatch(t);
  m ??= RegExp(r'^(\d{1,2})/(\d{1,2})\s').firstMatch(t);
  if (m != null) {
    final mo = int.parse(m.group(1)!), da = int.parse(m.group(2)!);
    if (mo < 1 || mo > 12 || da < 1 || da > 31) return null;
    var d = DateTime(now.year, mo, da);
    if (d.isBefore(base)) d = DateTime(now.year + 1, mo, da);
    return hit(d, m.group(0)!.length);
  }
  m = RegExp(r'^(\d{1,2})일\s').firstMatch(t);
  if (m != null) {
    final da = int.parse(m.group(1)!);
    if (da < 1 || da > 31) return null;
    var d = DateTime(now.year, now.month, da);
    if (d.isBefore(base)) d = DateTime(now.year, now.month + 1, da);
    return hit(d, m.group(0)!.length);
  }
  return null;
}
