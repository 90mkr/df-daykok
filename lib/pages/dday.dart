// 기념일 — 매년 돌아오는 날과 한 번뿐인 날. 남은 날 수로 보여 준다.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class DdayPage extends StatelessWidget {
  const DdayPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final list = store.annivsSorted(now);
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('기념일'), thin: tr('{0}개', [list.length])),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => openSheet(context, const AnnivSheet()),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLineDark, width: 1)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(children: [
                    Icon(Icons.add_rounded, size: 18, color: kInk),
                    SizedBox(width: 8),
                    Text(tr('기념일 추가'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3)),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              if (list.isEmpty) Empty(tr('생일, 결혼기념일, 시험 날처럼\n기다리는 날을 넣어 두세요.')),
              for (final a in list) _Row(a, now),
            ],
          );
        },
      );
}

class _Row extends StatelessWidget {
  final Anniv a;
  final DateTime now;
  const _Row(this.a, this.now);
  @override
  Widget build(BuildContext context) {
    final left = a.left(now);
    final n = a.next(now);
    final near = left >= 0 && left <= 7;
    return GestureDetector(
      onTap: () => openSheet(context, AnnivSheet(a: a)),
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          SizedBox(
            width: 92,
            child: Text(dLabel(left), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: left < 0 ? kMute : (near ? kBlue : kInk), height: 1, letterSpacing: -1)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ka(a.title), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.3, height: 1.3)),
              const SizedBox(height: 2),
              Text(a.lunar ? tr('음력 {0}월 {1}일 · 양력 {2}월 {3}일 {4}요일', [mdOf(a.day).$1, mdOf(a.day).$2, n.month, n.day, wk(n)]) : (a.yearly ? tr('매년 {0}월 {1}일 · {2}요일', [n.month, n.day, wk(n)]) : tr('{0}. {1}. {2} · {3}요일', [n.year, n.month, n.day, wk(n)])), style: const TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class AnnivSheet extends StatefulWidget {
  final Anniv? a;
  const AnnivSheet({super.key, this.a});
  @override
  State<AnnivSheet> createState() => _AnnivSheetState();
}

class _AnnivSheetState extends State<AnnivSheet> {
  late final _c = TextEditingController(text: widget.a?.title ?? '');
  late String _day = widget.a?.day ?? ymd(DateTime.now());
  late bool _yearly = widget.a?.yearly ?? true;
  late bool _lunar = widget.a?.lunar ?? false;

  Future<void> _pickNum(String title, int max, bool month) async {
    final md = mdOf(_day);
    final v = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 1; i <= max; i++)
                GestureDetector(
                  onTap: () => Navigator.pop(c, i),
                  child: Container(
                    width: 42,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: (month ? md.$1 : md.$2) == i ? kInk : Colors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1)),
                    child: Text('$i', style: TextStyle(fontSize: 14, color: (month ? md.$1 : md.$2) == i ? Colors.white : kInk)),
                  ),
                ),
            ]),
          ),
        ],
      ),
    );
    if (v == null || !mounted) return;
    setState(() => _day = '2000-${two(month ? v : md.$1)}-${two(month ? md.$2 : v)}');
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final init = parseYmd(_day);
    final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(1930), lastDate: DateTime(init.year + 30), helpText: tr('어느 날인가요?'));
    if (d == null || !mounted) return;
    setState(() => _day = ymd(d));
  }

  void _save() {
    final t = _c.text.trim();
    if (t.isEmpty) {
      toast(context, tr('이름을 적어 주세요'));
      return;
    }
    final a = widget.a;
    if (a == null) {
      store.annivs.add(Anniv(id: store.newId(), title: t, day: _day, yearly: _lunar || _yearly, lunar: _lunar));
    } else {
      a.title = t;
      a.day = _day;
      a.yearly = _lunar || _yearly;
      a.lunar = _lunar;
    }
    store.changed();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final d = parseYmd(_day);
    return SheetBody(title: tr('기념일'), thin: a == null ? tr('새로 넣기') : null, children: [
      Field(controller: _c, hint: tr('이름 (예: 어머니 생신)'), bold: true, autofocus: a == null),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.wb_sunny_outlined, tr('양력'), on: !_lunar, onTap: () => setState(() {
              _lunar = false;
              _day = ymd(parseYmd(_day)); // 달력에 없는 날이면 가까운 날로
            })),
        Act(Icons.nightlight_outlined, tr('음력'), on: _lunar, onTap: () => setState(() {
              _lunar = true;
              if (d.day > 30) _day = '${d.year}-${two(d.month)}-30';
            })),
      ]),
      const SizedBox(height: 8),
      if (_lunar)
        Wrap(spacing: 8, runSpacing: 8, children: [
          Act(Icons.calendar_today_outlined, tr('음력 {0}월', [mdOf(_day).$1]), onTap: () => _pickNum(tr('음력 몇 월인가요?'), 12, true)),
          Act(Icons.today_outlined, tr('{0}일', [mdOf(_day).$2]), onTap: () => _pickNum(tr('며칠인가요?'), 30, false)),
        ])
      else
        Wrap(spacing: 8, runSpacing: 8, children: [
          Act(Icons.calendar_today_outlined, '${d.year}. ${d.month}. ${d.day} ${wk(d)}', onTap: _pick),
          Act(Icons.autorenew_rounded, tr('매년 돌아옴'), on: _yearly, onTap: () => setState(() => _yearly = true)),
          Act(Icons.flag_outlined, tr('한 번뿐인 날'), on: !_yearly, onTap: () => setState(() => _yearly = false)),
        ]),
      if (_lunar)
        Padding(padding: EdgeInsets.only(top: 8), child: Text(tr('음력 날짜를 해마다 양력으로 바꿔 알려 드려요 (2049년까지).'), style: TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300))),
      const SizedBox(height: 10),
      Text(tr('그날 아침 9시에 알려 드려요.'), style: TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300)),
      const SizedBox(height: 16),
      Row(children: [
        if (a != null) ...[
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
            store.annivs.removeWhere((e) => e.id == a.id);
            store.changed();
            Navigator.pop(context);
          }),
          const SizedBox(width: 10),
        ],
        Expanded(child: InkBtn(tr('저장'), onTap: _save)),
      ]),
    ]);
  }
}
