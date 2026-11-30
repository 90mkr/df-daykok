// 일정으로 나누기 — 여러 날 일정을 적은 글을 통째로 붙여 넣으면 날짜별로 나눠 한 번에 넣는다 (대표님 11-30).
// 날짜는 줄 맨 앞의 「15일」「12월 15일」「12/15」로 읽고, 날짜 없는 줄은 바로 앞 날짜에 이어 붙인다.
// 시각은 믿기 어려워 그날 첫 줄에 적힌 것 하나만 잡는다. 넣기 전에 미리 보고 고치거나 뺄 수 있다.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class SplitItem {
  DateTime day;
  String time;
  String title;
  bool on = true;
  SplitItem(this.day, this.time, this.title);
}

const _lead = r'^[\s\-ㅡ—·•*]*';
final _reMD = RegExp('$_lead(?:(\\d{4})\\s*년\\s*)?(\\d{1,2})\\s*월\\s*(\\d{1,2})\\s*일(?!\\s*(?:간|동안|째|전|후|뒤))[\\s.,:)\\-~]*(.*)\$');
final _reD = RegExp('$_lead(\\d{1,2})\\s*일(?!\\s*(?:간|동안|째|전|후|뒤|차))[\\s.,:)\\-~]*(.*)\$');
final _reSl = RegExp('$_lead(\\d{1,2})\\s*/\\s*(\\d{1,2})(?!\\s*/?\\d)[\\s.,:)\\-~]*(.*)\$');
final _reM = RegExp('$_lead(?:(\\d{4})\\s*년\\s*)?(\\d{1,2})\\s*월(?!\\s*\\d)');
final _reT = RegExp(r'(오전|오후|아침|저녁|밤|낮|새벽)?[\s.]*(\d{1,2})\s*시\s*(반|(\d{1,2})\s*분)?');
final _reClock = RegExp(r'(\d{1,2}):(\d{2})');
final _trim = RegExp(r'^[\s\-ㅡ—·•*]+|[\s.]+$');

bool _okDay(int m, int d) => m >= 1 && m <= 12 && d >= 1 && d <= 31;

/// 글을 날짜별 일정으로 나눈다. 날짜를 하나도 못 읽으면 빈 목록.
List<SplitItem> splitPlans(String text, DateTime now) {
  var year = now.year, month = now.month;
  final raw = <(int, int, int, List<String>)>[];
  for (final line in text.split('\n')) {
    final l = line.trim();
    if (l.isEmpty) continue;
    var m = _reMD.firstMatch(l);
    if (m != null && _okDay(int.parse(m.group(2)!), int.parse(m.group(3)!))) {
      month = int.parse(m.group(2)!);
      year = m.group(1) != null ? int.parse(m.group(1)!) : (month < now.month ? now.year + 1 : now.year);
      raw.add((year, month, int.parse(m.group(3)!), [m.group(4) ?? '']));
      continue;
    }
    m = _reSl.firstMatch(l);
    if (m != null && _okDay(int.parse(m.group(1)!), int.parse(m.group(2)!))) {
      month = int.parse(m.group(1)!);
      year = month < now.month ? now.year + 1 : now.year;
      raw.add((year, month, int.parse(m.group(2)!), [m.group(3) ?? '']));
      continue;
    }
    m = _reD.firstMatch(l);
    if (m != null && _okDay(month, int.parse(m.group(1)!))) {
      raw.add((year, month, int.parse(m.group(1)!), [m.group(2) ?? '']));
      continue;
    }
    // 「12월」만 적힌 머리 줄: 그 뒤 「15일」들의 달을 정한다 (아직 날짜가 안 나왔거나 아주 짧은 줄일 때만)
    m = _reM.firstMatch(l);
    if (m != null && (raw.isEmpty || l.length < 8)) {
      final mm = int.parse(m.group(2)!);
      if (mm >= 1 && mm <= 12) {
        month = mm;
        year = m.group(1) != null ? int.parse(m.group(1)!) : (mm < now.month ? now.year + 1 : now.year);
        continue;
      }
    }
    if (raw.isNotEmpty) raw.last.$4.add(l);
  }
  final out = <SplitItem>[];
  for (final r in raw) {
    final lines = [for (final x in r.$4) x.replaceAll(_trim, '')].where((x) => x.isNotEmpty).toList();
    if (lines.isEmpty) continue;
    // 달에 없는 날(2월 30일)은 건너뛴다
    final day = DateTime(r.$1, r.$2, r.$3);
    if (day.month != r.$2) continue;
    out.add(SplitItem(day, _timeOf(r.$4.first), lines.join(' · ')));
  }
  return out;
}

/// 첫 줄에 적힌 시각 하나 (없으면 빈 글). 「오후·저녁·밤」이면 12시간을 더하고, 아무 말 없이 1~6시면 낮으로 본다.
String _timeOf(String head) {
  final c = _reClock.firstMatch(head);
  if (c != null) {
    final h = int.parse(c.group(1)!), mi = int.parse(c.group(2)!);
    if (h < 24 && mi < 60) return '${two(h)}:${two(mi)}';
  }
  final m = _reT.firstMatch(head);
  if (m == null) return '';
  var h = int.parse(m.group(2)!);
  if (h > 24) return '';
  final mi = m.group(3) == '반' ? 30 : (m.group(4) != null ? int.parse(m.group(4)!) : 0);
  if (mi > 59) return '';
  final w = m.group(1) ?? '';
  if ((w == '오후' || w == '저녁' || w == '밤' || w == '낮') && h < 12) h += 12;
  if (w.isEmpty && h >= 1 && h <= 6) h += 12;
  if (h == 24) h = 0;
  return '${two(h)}:${two(mi)}';
}

/// 붙여 넣기 → 미리 보기 → 모두 넣기
class SplitSheet extends StatefulWidget {
  final String text;
  final VoidCallback? onDone; // 넣은 뒤 (메모에서 왔으면 그 메모를 지울지 묻는 데 쓴다)
  const SplitSheet({super.key, this.text = '', this.onDone});
  @override
  State<SplitSheet> createState() => _SplitSheetState();
}

class _SplitSheetState extends State<SplitSheet> {
  late final _c = TextEditingController(text: widget.text);
  List<SplitItem> _items = [];
  bool _tried = false;

  @override
  void initState() {
    super.initState();
    if (widget.text.trim().isNotEmpty) _split();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _split() {
    _items = splitPlans(_c.text, DateTime.now());
    _tried = true;
  }

  Future<void> _edit(SplitItem it) async {
    final t = await askText(context, tr('{0}월 {1}일 {2}', [it.day.month, it.day.day, wk(it.day)]), init: it.title, hint: tr('일정'));
    if (t == null || !mounted) return;
    setState(() {
      it.title = t.trim();
      if (it.title.isEmpty) it.on = false;
    });
  }

  void _addAll() {
    final list = _items.where((e) => e.on && e.title.isNotEmpty).toList();
    for (final e in list) {
      store.addPlan(e.title, ymd(e.day), e.time);
    }
    Navigator.pop(context);
    toast(context, tr('일정 {0}건을 넣었어요', [list.length]));
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final n = _items.where((e) => e.on && e.title.isNotEmpty).length;
    return SheetBody(title: tr('일정으로 나누기'), thin: _items.isEmpty ? '' : tr('{0}건', [_items.length]), children: [
      if (_items.isEmpty) ...[
        Field(controller: _c, minLines: 5, maxLines: 10, autofocus: widget.text.isEmpty, hint: tr('여러 날 일정을 적은 글을 붙여 넣으세요.\n예:\n12월\n15일 아침 7시 반 출발\n16일 점심 약속')),
        const SizedBox(height: 8),
        Text(ka(_tried ? tr('날짜를 읽지 못했어요. 줄 맨 앞에 「15일」「12월 15일」「12/15」처럼 적어 주세요.') : tr('줄 맨 앞의 「15일」「12월 15일」「12/15」를 날짜로 읽고, 날짜 없는 줄은 앞 날짜에 이어 붙입니다.')),
            style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w300, color: _tried ? kRed : kMute)),
        const SizedBox(height: 16),
        InkBtn(tr('나누기'), onTap: () => setState(_split)),
      ] else ...[
        for (final it in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine, width: 1)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // 넣을지 말지
                GestureDetector(
                  onTap: () => setState(() => it.on = !it.on),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 13, 10, 13),
                    child: Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(color: it.on ? kInk : kField, borderRadius: BorderRadius.circular(6), border: Border.all(color: it.on ? kInk : kMute, width: 1)),
                      child: it.on ? Icon(Icons.check_rounded, size: 14, color: kOnInk) : null,
                    ),
                  ),
                ),
                // 날짜 · 시각 · 내용 (누르면 고친다)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _edit(it),
                    behavior: HitTestBehavior.opaque,
                    child: Opacity(
                      opacity: it.on ? 1 : 0.4,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 12, 11),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text.rich(TextSpan(children: [
                            TextSpan(text: tr('{0}월 {1}일', [it.day.month, it.day.day]), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                            TextSpan(text: '  ${wk(it.day)}', style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                            if (it.time.isNotEmpty) TextSpan(text: '   ${it.time}', style: TextStyle(fontWeight: FontWeight.w700, color: kBlue)),
                          ]), style: const TextStyle(fontSize: 13, letterSpacing: -0.3)),
                          const SizedBox(height: 3),
                          Text(ka(it.title), maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3)),
                        ]),
                      ),
                    ),
                  ),
                ),
                // 시각 빼기
                if (it.time.isNotEmpty)
                  GestureDetector(
                    onTap: () => setState(() => it.time = ''),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(padding: const EdgeInsets.fromLTRB(4, 11, 12, 10), child: Text(tr('시간 빼기'), style: TextStyle(fontSize: 11.5, color: kSub))),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 2),
        Text(ka(tr('내용을 누르면 고칠 수 있어요. 시각은 그날 첫 줄에 적힌 것 하나만 잡습니다.')), style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w300, color: kMute)),
        const SizedBox(height: 16),
        Row(children: [
          InkBtn(tr('다시 적기'), line: true, onTap: () => setState(() {
                _items = [];
                _tried = false;
              })),
          const SizedBox(width: 10),
          Expanded(child: n == 0 ? Opacity(opacity: 0.4, child: InkBtn(tr('모두 넣기'), onTap: () {})) : InkBtn(tr('{0}건 모두 넣기', [n]), onTap: _addAll)),
        ]),
      ],
    ]);
  }
}
