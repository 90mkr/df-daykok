// 가계부 — 쓴 돈을 탁 적는다. 「점심 8000」처럼 적으면 끝의 숫자가 금액이 된다.
// 달마다: 쓴 돈(크게) · 들어온 돈 · 남은 돈, 어디에 많이 썼는지 막대, 날짜별 목록.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// 분류 (지출 · 수입). 저장은 한국어 이름 그대로, 보여 줄 때 tr.
const kOutCats = <(String, IconData)>[
  ('식비', Icons.restaurant_outlined),
  ('카페·간식', Icons.local_cafe_outlined),
  ('장보기', Icons.shopping_basket_outlined),
  ('교통', Icons.directions_bus_outlined),
  ('생활', Icons.home_outlined),
  ('쇼핑', Icons.shopping_bag_outlined),
  ('병원·약', Icons.local_pharmacy_outlined),
  ('문화·여가', Icons.movie_outlined),
  ('기타', Icons.more_horiz_rounded),
];
const kInCats = <(String, IconData)>[
  ('월급', Icons.payments_outlined),
  ('용돈', Icons.savings_outlined),
  ('기타', Icons.more_horiz_rounded),
];

IconData catIcon(Money m) {
  for (final c in (m.income ? kInCats : kOutCats)) {
    if (c.$1 == m.cat) return c.$2;
  }
  return Icons.more_horiz_rounded;
}

/// 1234567 → 1,234,567
String won(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// 「점심 8000」「8,000 점심」「커피 4.5천」… 에서 금액과 글을 나눈다. 숫자가 없으면 null.
(int, String)? parseMoney(String raw) {
  final m = RegExp(r'(\d[\d,]*)\s*(만|천)?\s*(원)?').allMatches(raw).toList();
  if (m.isEmpty) return null;
  final hit = m.last;
  var n = int.tryParse(hit.group(1)!.replaceAll(',', '')) ?? 0;
  if (hit.group(2) == '만') n *= 10000;
  if (hit.group(2) == '천') n *= 1000;
  if (n <= 0) return null;
  final text = (raw.substring(0, hit.start) + raw.substring(hit.end)).trim();
  return (n, text);
}

/// 적은 글로 분류 짐작 (틀리면 눌러서 바꾸면 된다)
String guessCat(String t) {
  bool has(List<String> w) => w.any(t.contains);
  if (has(['커피', '카페', '빵', '간식', '음료', '디저트'])) return '카페·간식';
  if (has(['마트', '장보기', '시장', '편의점'])) return '장보기';
  if (has(['버스', '지하철', '택시', '주유', '기름', '주차', '교통'])) return '교통';
  if (has(['병원', '약국', '약', '치과'])) return '병원·약';
  if (has(['영화', '책', '공연', '여행', '게임'])) return '문화·여가';
  if (has(['옷', '신발', '쇼핑'])) return '쇼핑';
  if (has(['관리비', '전기', '가스', '수도', '통신', '월세', '세제', '휴지'])) return '생활';
  if (has(['점심', '저녁', '아침', '밥', '식사', '배달', '치킨', '회식'])) return '식비';
  return '기타';
}

class MoneyPage extends StatefulWidget {
  const MoneyPage({super.key});
  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _quick(String raw) {
    final p = parseMoney(raw);
    if (p == null) {
      toast(context, tr('금액을 숫자로 함께 적어 주세요 (예: 점심 8000)'));
      return;
    }
    final now = DateTime.now();
    final isNow = _month.year == now.year && _month.month == now.month;
    store.addMoney(Money(id: store.newId(), day: ymd(isNow ? now : _month), amount: p.$1, income: false, cat: guessCat(p.$2), memo: p.$2, at: now.millisecondsSinceEpoch));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final key = '${_month.year}-${two(_month.month)}';
          final list = store.moneys.where((m) => m.day.startsWith(key)).toList()..sort((a, b) => b.day == a.day ? b.at.compareTo(a.at) : b.day.compareTo(a.day));
          final out = list.where((m) => !m.income).fold<int>(0, (s, m) => s + m.amount);
          final inc = list.where((m) => m.income).fold<int>(0, (s, m) => s + m.amount);
          final isNow = _month.year == now.year && _month.month == now.month;
          // 분류별 지출 (많은 순)
          final by = <String, int>{};
          for (final m in list.where((m) => !m.income)) {
            by[m.cat] = (by[m.cat] ?? 0) + m.amount;
          }
          final cats = by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
          final rows = <Widget>[];
          String? last;
          for (final m in list) {
            if (m.day != last) {
              last = m.day;
              final d = parseYmd(m.day);
              final sum = list.where((e) => e.day == m.day && !e.income).fold<int>(0, (s, e) => s + e.amount);
              rows.add(Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 4),
                child: Row(children: [
                  SecLabel(dayLabel(d, now)),
                  const SizedBox(width: 7),
                  Text(wk(d), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute)),
                  const SizedBox(width: 10),
                  Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
                  if (sum > 0) Padding(padding: const EdgeInsets.only(left: 10), child: Text('-${won(sum)}', style: TextStyle(fontSize: 11.5, color: kSub))),
                ]),
              ));
            }
            rows.add(_MoneyRow(m));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('가계부'), thin: '${_month.year}. ${_month.month}', right: Row(mainAxisSize: MainAxisSize.min, children: [
                _Arrow(Icons.chevron_left_rounded, () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
                _Arrow(Icons.chevron_right_rounded, isNow ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
              ])),
              const SizedBox(height: 22),
              QuickInput(hint: tr('쓴 돈 적기 (예: 점심 8000)'), voice: true, onSubmit: _quick),
              const SizedBox(height: 22),
              // 이번 달: 쓴 돈은 크게, 들어온 돈·남은 돈은 작게
              Text(tr('쓴 돈'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: kSub)),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: won(out), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1.6)),
                  TextSpan(text: tr(' 원'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w300, color: kSub)),
                ]),
                textScaler: TextScaler.noScaling,
                style: TextStyle(color: kInk, height: 1.1),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: tr('들어온 돈 '), style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                  TextSpan(text: won(inc), style: TextStyle(fontWeight: FontWeight.w600, color: kBlue)),
                ]), style: const TextStyle(fontSize: 12.5)),
                const SizedBox(width: 16),
                if (inc > 0)
                  Text.rich(TextSpan(children: [
                    TextSpan(text: tr('남은 돈 '), style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                    TextSpan(text: won(inc - out), style: TextStyle(fontWeight: FontWeight.w600, color: inc - out < 0 ? kRed : kInk)),
                  ]), style: const TextStyle(fontSize: 12.5)),
              ]),
              // 어디에 많이 썼나 (위 네 가지)
              if (cats.isNotEmpty) ...[
                const SizedBox(height: 18),
                for (final c in cats.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(children: [
                      SizedBox(width: 78, child: Text(tr(c.key), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kInk, letterSpacing: -0.2))),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (_, b) => Align(
                            alignment: Alignment.centerLeft,
                            child: Container(width: (b.maxWidth * c.value / cats.first.value).clamp(3.0, b.maxWidth), height: 7, decoration: BoxDecoration(color: c.key == cats.first.key ? kInk : kMute, borderRadius: BorderRadius.circular(4))),
                          ),
                        ),
                      ),
                      SizedBox(width: 82, child: Text(won(c.value), textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: kInk))),
                    ]),
                  ),
              ],
              if (list.isEmpty) Empty(isNow ? tr('위 칸에 「점심 8000」처럼 적어 보세요.\n끝의 숫자가 금액이 됩니다.') : tr('이 달에 적은 것이 없어요.')),
              ...rows,
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Act(Icons.add_rounded, tr('들어온 돈 적기'), onTap: () => openSheet(context, MoneySheet(Money(id: store.newId(), day: ymd(isNow ? now : _month), amount: 0, income: true, cat: '월급', memo: '', at: now.millisecondsSinceEpoch), isNew: true))),
              ),
            ],
          );
        },
      );
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _Arrow(this.icon, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(width: 32, height: 34, child: Icon(icon, size: 24, color: onTap == null ? headSub(context).withValues(alpha: 0.45) : headInk(context))),
      );
}

class _MoneyRow extends StatelessWidget {
  final Money m;
  const _MoneyRow(this.m);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openSheet(context, MoneySheet(m)),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Icon(catIcon(m), size: 19, color: kSub),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.memo.isEmpty ? tr(m.cat) : ka(m.memo), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3, height: 1.3)),
                if (m.memo.isNotEmpty) Text(tr(m.cat), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute, height: 1.3)),
              ]),
            ),
            const SizedBox(width: 10),
            Text('${m.income ? '+' : '-'}${won(m.amount)}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: m.income ? kBlue : kInk, letterSpacing: -0.2)),
          ]),
        ),
      );
}

class MoneySheet extends StatefulWidget {
  final Money m;
  final bool isNew;
  const MoneySheet(this.m, {super.key, this.isNew = false});
  @override
  State<MoneySheet> createState() => _MoneySheetState();
}

class _MoneySheetState extends State<MoneySheet> {
  late final _amt = TextEditingController(text: widget.m.amount > 0 ? '${widget.m.amount}' : '');
  late final _memo = TextEditingController(text: widget.m.memo);
  late bool _income = widget.m.income;
  late String _cat = widget.m.cat;
  late String _day = widget.m.day;

  @override
  void dispose() {
    _amt.dispose();
    _memo.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: parseYmd(_day), firstDate: DateTime(now.year - 10), lastDate: DateTime(now.year + 1), helpText: tr('어느 날인가요?'));
    if (d != null) setState(() => _day = ymd(d));
  }

  void _save() {
    final n = int.tryParse(_amt.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (n <= 0) {
      toast(context, tr('금액을 적어 주세요'));
      return;
    }
    final m = widget.m;
    m
      ..amount = n
      ..income = _income
      ..cat = _cat
      ..memo = _memo.text.trim()
      ..day = _day;
    if (widget.isNew) {
      store.addMoney(m);
    } else {
      store.changed();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = parseYmd(_day);
    final cats = _income ? kInCats : kOutCats;
    return SheetBody(title: tr('가계부'), thin: _income ? tr('들어온 돈') : tr('쓴 돈'), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.remove_rounded, tr('쓴 돈'), on: !_income, onTap: () => setState(() {
              _income = false;
              _cat = '기타';
            })),
        Act(Icons.add_rounded, tr('들어온 돈'), on: _income, onTap: () => setState(() {
              _income = true;
              _cat = '월급';
            })),
        Act(Icons.calendar_today_outlined, tr('{0}월 {1}일', [d.month, d.day]), onTap: _pickDay),
      ]),
      const SizedBox(height: 12),
      Field(controller: _amt, hint: tr('금액'), bold: true, number: true, autofocus: widget.isNew),
      const SizedBox(height: 8),
      Field(controller: _memo, hint: tr('어디에 (예: 점심)')),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in cats) Act(c.$2, tr(c.$1), on: _cat == c.$1, onTap: () => setState(() => _cat = c.$1)),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        if (!widget.isNew) ...[
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
            store.removeMoney(widget.m);
            Navigator.pop(context);
          }),
          const SizedBox(width: 10),
        ],
        Expanded(child: InkBtn(tr('저장'), onTap: _save)),
      ]),
    ]);
  }
}
