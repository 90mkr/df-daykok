// 메모 — 데이콕의 첫 화면. 떠오르는 대로 탁 적고, 분류는 나중에.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class MemoPage extends StatelessWidget {
  const MemoPage({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final pins = store.memos.where((m) => m.pin).toList()..sort((a, b) => b.at.compareTo(a.at));
          final rest = store.memos.where((m) => !m.pin).toList()..sort((a, b) => b.at.compareTo(a.at));

          final rows = <Widget>[];
          if (pins.isNotEmpty) {
            rows.add(const _Group('고정', ''));
            for (final m in pins) {
              rows.add(_MemoRow(m, showDay: true));
            }
          }
          String? last;
          for (final m in rest) {
            final d = ymd(m.time);
            if (d != last) {
              last = d;
              final lb = dayLabel(m.time, now);
              rows.add(_Group(lb, lb.contains('월') ? '${wk(m.time)}요일' : '${m.time.month}.${m.time.day} ${wk(m.time)}'));
            }
            rows.add(_MemoRow(m));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 26, kPadR, 60),
            children: [
              // 오늘 날짜: 큰 숫자 + 작은 글 (크기 차이를 크게)
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${now.day}', style: const TextStyle(fontSize: 62, fontWeight: FontWeight.w700, height: 0.95, letterSpacing: -3, color: kInk)),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${now.year}. ${now.month}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w300, color: kSub, height: 1.2)),
                    const SizedBox(height: 2),
                    Text('${wk(now)}요일', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk, height: 1.2, letterSpacing: -0.4)),
                  ]),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Text.rich(TextSpan(children: [
                    const TextSpan(text: '메모 ', style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                    TextSpan(text: '${store.memos.length}', style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                  ]), style: const TextStyle(fontSize: 12.5)),
                ),
              ]),
              const SizedBox(height: 22),
              QuickInput(hint: '지금 떠오른 것, 탁 적기', multi: true, onSubmit: (t) => store.addMemo(t)),
              const SizedBox(height: 8),
              if (rows.isEmpty) const Empty('아직 적은 것이 없어요.\n위 칸에 한 줄 적어 보세요.'),
              ...rows,
            ],
          );
        },
      );
}

class _Group extends StatelessWidget {
  final String label;
  final String thin;
  const _Group(this.label, this.thin);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 6),
        child: Row(children: [
          Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.2)),
          const SizedBox(width: 7),
          Text(thin, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute)),
          const SizedBox(width: 10),
          const Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
        ]),
      );
}

class _MemoRow extends StatelessWidget {
  final Memo m;
  final bool showDay;
  const _MemoRow(this.m, {this.showDay = false});
  @override
  Widget build(BuildContext context) {
    final head = firstLine(m.text);
    final body = restLines(m.text);
    return InkWell(
      onTap: () => openSheet(context, MemoSheet(m)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 46,
            child: Padding(
              padding: const EdgeInsets.only(top: 2.5),
              child: Text(showDay ? '${m.time.month}.${m.time.day}' : hm(m.time), style: const TextStyle(fontSize: 11.5, color: kMute, fontWeight: FontWeight.w400, letterSpacing: -0.2)),
            ),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ka(head), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, height: 1.4, color: kInk, fontWeight: FontWeight.w500, letterSpacing: -0.3)),
              if (body.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(ka(body), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.4, color: kSub, letterSpacing: -0.2)),
                ),
            ]),
          ),
          if (m.pin) const Padding(padding: EdgeInsets.only(left: 8, top: 2), child: Icon(Icons.push_pin_outlined, size: 14, color: kBlue)),
        ]),
      ),
    );
  }
}

/// 메모 한 개: 고치기 · 고정 · 다른 곳으로 보내기 · 지우기
class MemoSheet extends StatefulWidget {
  final Memo m;
  const MemoSheet(this.m, {super.key});
  @override
  State<MemoSheet> createState() => _MemoSheetState();
}

class _MemoSheetState extends State<MemoSheet> {
  late final _c = TextEditingController(text: widget.m.text);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Memo get m => widget.m;
  String get _text => _c.text.trim();

  void _save() {
    if (_text.isEmpty) {
      store.removeMemo(m);
    } else {
      m.text = _text;
      store.changed();
    }
    Navigator.pop(context);
  }

  void _toTodo() {
    if (_text.isEmpty) return;
    store.memos.removeWhere((e) => e.id == m.id);
    store.addTodo(firstLine(_text));
    Navigator.pop(context);
    toast(context, '할 일로 보냈어요');
  }

  Future<void> _toPlan() async {
    if (_text.isEmpty) return;
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: now, firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 5), helpText: '언제 일정인가요?');
    if (d == null || !mounted) return;
    store.memos.removeWhere((e) => e.id == m.id);
    store.addPlan(firstLine(_text), ymd(d));
    Navigator.pop(context);
    toast(context, '${d.month}월 ${d.day}일 일정으로 보냈어요');
  }

  Future<void> _toKeep() async {
    if (_text.isEmpty) return;
    if (store.shelves.isEmpty) store.addShelf('자주 꺼내 보는 것');
    final s = await showDialog<Shelf>(
      context: context,
      builder: (c) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('어느 분류에 보관할까요?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        children: [
          for (final s in store.shelves)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, s),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
              child: Text(s.name, style: const TextStyle(fontSize: 15, color: kInk)),
            ),
        ],
      ),
    );
    if (s == null || !mounted) return;
    final body = restLines(_text);
    store.memos.removeWhere((e) => e.id == m.id);
    store.addKeep(s, firstLine(_text), body);
    Navigator.pop(context);
    toast(context, '「${s.name}」에 보관했어요');
  }

  Future<void> _delete() async {
    if (!await confirm(context, '이 메모를 지울까요?')) return;
    if (!mounted) return;
    store.removeMemo(m);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SheetBody(
        title: '메모',
        thin: '${dayLabel(m.time, DateTime.now())} ${hm(m.time)}',
        children: [
          Field(controller: _c, minLines: 4, maxLines: 10, hint: '내용'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Act(m.pin ? Icons.push_pin : Icons.push_pin_outlined, m.pin ? '고정됨' : '고정', on: m.pin, onTap: () {
              setState(() => m.pin = !m.pin);
              store.changed();
            }),
            Act(Icons.check_box_outlined, '할 일로', onTap: _toTodo),
            Act(Icons.calendar_today_outlined, '일정으로', onTap: _toPlan),
            Act(Icons.folder_outlined, '보관함으로', onTap: _toKeep),
            Act(Icons.copy_rounded, '복사', onTap: () => copyText(context, _text)),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            InkBtn('지우기', line: true, color: kRed, onTap: _delete),
            const SizedBox(width: 10),
            Expanded(child: InkBtn('저장', onTap: _save)),
          ]),
        ],
      );
}
