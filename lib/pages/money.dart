// 가계부 — 쓴 돈을 탁 적는다. 「점심 8000」처럼 적으면 끝의 숫자가 금액이 된다.
// 달마다: 예산에서 남은 돈(크게)·하루에 쓸 수 있는 돈, 지난달 같은 날과 견주기, 어디에 많이 썼는지 막대, 날짜별 목록.
// 매달 나가는 돈(월세·통신비…)은 「고정 지출」에 한 번 넣어 두면 정한 날에 저절로 들어간다.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// 분류 그림 (이름으로 찾고, 새로 만든 분류는 꼬리표 그림)
const _catIcons = <String, IconData>{
  '식비': Icons.restaurant_outlined,
  '카페·간식': Icons.local_cafe_outlined,
  '장보기': Icons.shopping_basket_outlined,
  '교통': Icons.directions_bus_outlined,
  '생활': Icons.home_outlined,
  '쇼핑': Icons.shopping_bag_outlined,
  '병원·약': Icons.local_pharmacy_outlined,
  '문화·여가': Icons.movie_outlined,
  '기타': Icons.more_horiz_rounded,
  '월급': Icons.payments_outlined,
  '용돈': Icons.savings_outlined,
};
const _payIcons = <String, IconData>{'카드': Icons.credit_card_outlined, '현금': Icons.money_outlined, '계좌': Icons.account_balance_outlined};

/// 분류에 고를 수 있는 그림
const kCatIconSet = <String, IconData>{
  'food': Icons.restaurant_outlined,
  'cafe': Icons.local_cafe_outlined,
  'basket': Icons.shopping_basket_outlined,
  'bus': Icons.directions_bus_outlined,
  'car': Icons.directions_car_outlined,
  'home': Icons.home_outlined,
  'bag': Icons.shopping_bag_outlined,
  'health': Icons.local_pharmacy_outlined,
  'movie': Icons.movie_outlined,
  'baby': Icons.child_care_outlined,
  'pet': Icons.pets_outlined,
  'school': Icons.school_outlined,
  'gift': Icons.card_giftcard_outlined,
  'phone': Icons.smartphone_outlined,
  'bolt': Icons.bolt_outlined,
  'beauty': Icons.content_cut_outlined,
  'sport': Icons.fitness_center_outlined,
  'trip': Icons.flight_outlined,
  'book': Icons.menu_book_outlined,
  'drink': Icons.local_bar_outlined,
  'shield': Icons.shield_outlined,
  'pay': Icons.payments_outlined,
  'save': Icons.savings_outlined,
  'work': Icons.work_outline_rounded,
  'chart': Icons.trending_up_rounded,
  'tag': Icons.label_outline_rounded,
  'etc': Icons.more_horiz_rounded,
};

IconData catIconOf(String cat) => kCatIconSet[store.catIcons[cat]] ?? _catIcons[cat] ?? Icons.label_outline_rounded;
IconData payIconOf(String pay) => _payIcons[pay] ?? Icons.account_balance_wallet_outlined;

/// 「점심 8000」「8,000 점심」「택시 1만」… 에서 금액과 글을 나눈다. 숫자가 없으면 null.
(int, String)? parseMoney(String raw) {
  final m = RegExp(r'(\d[\d.,]*)\s*(만|천)?\s*(원)?').allMatches(raw).toList();
  if (m.isEmpty) return null;
  final hit = m.last;
  var n = parseAmt(hit.group(1)!);
  // 「1만」「5천」은 원화에서만
  if (gCur.code == 'KRW') {
    if (hit.group(2) == '만') n *= 10000;
    if (hit.group(2) == '천') n *= 1000;
  }
  if (n <= 0) return null;
  final text = (raw.substring(0, hit.start) + raw.substring(hit.end)).trim();
  return (n, text);
}

/// 적은 글로 분류 짐작 (틀리면 눌러서 바꾸면 된다). 지운 분류로는 짐작하지 않는다.
String guessCat(String t) {
  final low = t.toLowerCase();
  bool has(List<String> w) => w.any(low.contains);
  String g = '기타';
  if (has(['커피', '카페', '빵', '간식', '음료', '디저트', 'coffee', 'cafe', 'snack', 'tea', 'bakery', 'dessert'])) {
    g = '카페·간식';
  } else if (has(['마트', '장보기', '시장', '편의점', 'grocer', 'market', 'supermarket'])) {
    g = '장보기';
  } else if (has(['버스', '지하철', '택시', '주유', '기름', '주차', '교통', 'bus', 'subway', 'metro', 'taxi', 'uber', 'gas', 'fuel', 'parking', 'train'])) {
    g = '교통';
  } else if (has(['병원', '약국', '약', '치과', 'doctor', 'pharmacy', 'dentist', 'hospital', 'medicine'])) {
    g = '병원·약';
  } else if (has(['영화', '책', '공연', '여행', '게임', 'movie', 'book', 'concert', 'trip', 'game'])) {
    g = '문화·여가';
  } else if (has(['옷', '신발', '쇼핑', 'clothes', 'shoes', 'shopping'])) {
    g = '쇼핑';
  } else if (has(['관리비', '전기', '가스', '수도', '통신', '월세', '세제', '휴지', 'rent', 'electric', 'water', 'internet', 'phone', 'utilit'])) {
    g = '생활';
  } else if (has(['점심', '저녁', '아침', '밥', '식사', '배달', '치킨', '회식', 'lunch', 'dinner', 'breakfast', 'meal', 'pizza', 'restaurant', 'food'])) {
    g = '식비';
  }
  // 내가 만든 분류 이름이 글에 들어 있으면 그것이 먼저
  for (final c in store.outCats) {
    if (c != '기타' && !_catIcons.containsKey(c) && t.contains(c)) return c;
  }
  if (store.outCats.contains(g)) return g;
  return store.outCats.contains('기타') ? '기타' : (store.outCats.isEmpty ? '기타' : store.outCats.last);
}

class MoneyPage extends StatefulWidget {
  const MoneyPage({super.key});
  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => store.applyFixed());
  }

  void _quick(String raw) {
    final p = parseMoney(raw);
    if (p == null) {
      toast(context, tr('금액을 숫자로 함께 적어 주세요 (예: 점심 8000)'));
      return;
    }
    final now = DateTime.now();
    final isNow = _month.year == now.year && _month.month == now.month;
    store.addMoney(Money(id: store.newId(), day: ymd(isNow ? now : _month), amount: p.$1, income: false, cat: guessCat(p.$2), memo: p.$2, at: now.millisecondsSinceEpoch, pay: store.lastPay));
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
          final lastDay = DateTime(_month.year, _month.month + 1, 0).day;
          final budget = store.budget;
          final left = budget - out;
          final daysLeft = isNow ? (lastDay - now.day + 1) : 0;
          // 지난달 같은 날까지와 견주기
          final prev = DateTime(_month.year, _month.month - 1);
          final until = isNow ? now.day : 31;
          final prevOut = store.spentUntil(prev, until);
          final diff = out - prevOut;
          // 분류별·결제 수단별 지출
          final by = <String, int>{};
          final byPay = <String, int>{};
          for (final m in list.where((m) => !m.income)) {
            by[m.cat] = (by[m.cat] ?? 0) + m.amount;
            if (m.pay.isNotEmpty) byPay[m.pay] = (byPay[m.pay] ?? 0) + m.amount;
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
          Widget small(String label, String value, Color c) => Text.rich(TextSpan(children: [
                TextSpan(text: label, style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                TextSpan(text: value, style: TextStyle(fontWeight: FontWeight.w600, color: c)),
              ]), style: const TextStyle(fontSize: 12.5));
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('가계부'), thin: '${_month.year}. ${_month.month}', right: Row(mainAxisSize: MainAxisSize.min, children: [
                _Arrow(Icons.chevron_left_rounded, () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
                _Arrow(Icons.chevron_right_rounded, isNow ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
                // 가계부 전용 설정 (예산·분류·결제 수단·고정 지출)
                _Arrow(Icons.settings_outlined, () => openMoneySet(context), size: 21),
              ])),
              const SizedBox(height: 22),
              QuickInput(hint: tr('예: 점심 8000'), voice: true, onSubmit: _quick),
              const SizedBox(height: 22),
              // 예산이 있으면 「남은 돈」이 주인공, 없으면 「쓴 돈」
              Text(budget > 0 ? (left >= 0 ? tr('남은 돈') : tr('예산을 넘었어요')) : tr('쓴 돈'), style: TextStyle(fontSize: 12, fontWeight: left < 0 && budget > 0 ? FontWeight.w600 : FontWeight.w300, color: left < 0 && budget > 0 ? kRed : kSub)),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(children: [
                  if (gCur.before) TextSpan(text: '${gCur.sym} ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w300, color: kSub)),
                  TextSpan(text: won(budget > 0 ? left : out), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1.6)),
                  if (!gCur.before) TextSpan(text: ' ${gCur.sym}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w300, color: kSub)),
                ]),
                textScaler: TextScaler.noScaling,
                style: TextStyle(color: budget > 0 && left < 0 ? kRed : kInk, height: 1.1),
              ),
              if (budget > 0) ...[
                const SizedBox(height: 10),
                // 예산 막대
                LayoutBuilder(
                  builder: (_, b) => Stack(children: [
                    Container(height: 6, decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(3))),
                    Container(width: b.maxWidth * (out / budget).clamp(0.0, 1.0), height: 6, decoration: BoxDecoration(color: left < 0 ? kRed : kInk, borderRadius: BorderRadius.circular(3))),
                  ]),
                ),
                const SizedBox(height: 9),
                Wrap(spacing: 16, runSpacing: 4, children: [
                  small(tr('예산 '), won(budget), kInk),
                  small(tr('쓴 돈 '), won(out), kInk),
                  if (isNow && left > 0 && daysLeft > 0) small(tr('하루 '), won(left ~/ daysLeft), kBlue),
                ]),
              ],
              const SizedBox(height: 6),
              Wrap(spacing: 16, runSpacing: 4, children: [
                if (inc > 0) small(tr('들어온 돈 '), won(inc), kBlue),
                if (inc > 0) small(tr('들어온 돈에서 남은 돈 '), won(inc - out), inc - out < 0 ? kRed : kInk),
                if (prevOut > 0) small(isNow ? tr('지난달 이맘때보다 ') : tr('지난달보다 '), '${diff > 0 ? '+' : ''}${won(diff)}', diff > 0 ? kRed : kBlue),
                for (final e in byPay.entries) small('${tr(e.key)} ', won(e.value), kInk),
              ]),
              // 어디에 많이 썼나 (위 다섯 가지)
              if (cats.isNotEmpty) ...[
                const SizedBox(height: 18),
                for (final c in cats.take(5))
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
              const SizedBox(height: 18),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Act(Icons.add_rounded, tr('들어온 돈 적기'), onTap: () => openSheet(context, MoneySheet(Money(id: store.newId(), day: ymd(isNow ? now : _month), amount: 0, income: true, cat: store.inCats.isEmpty ? '기타' : store.inCats.first, memo: '', at: now.millisecondsSinceEpoch), isNew: true))),
                Act(Icons.event_repeat_outlined, store.fixeds.isEmpty ? tr('고정 지출') : tr('고정 지출 {0}', [store.fixeds.length]), onTap: () => openSheet(context, const FixedListSheet())),
              ]),
            ],
          );
        },
      );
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

class _MoneyRow extends StatelessWidget {
  final Money m;
  const _MoneyRow(this.m);
  @override
  Widget build(BuildContext context) {
    final sub = [if (m.memo.isNotEmpty) tr(m.cat), if (m.pay.isNotEmpty) tr(m.pay), if (m.fx.isNotEmpty) tr('고정')].join(' · ');
    return GestureDetector(
      onTap: () => openSheet(context, MoneySheet(m)),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Icon(catIconOf(m.cat), size: 19, color: kSub),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.memo.isEmpty ? tr(m.cat) : ka(m.memo), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3, height: 1.3)),
              if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute, height: 1.3)),
            ]),
          ),
          const SizedBox(width: 10),
          Text('${m.income ? '+' : '-'}${won(m.amount)}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: m.income ? kBlue : kInk, letterSpacing: -0.2)),
        ]),
      ),
    );
  }
}

/// 분류·결제 수단 고르는 줄 (가계부 창과 고정 지출 창이 같이 쓴다)
class _Picks extends StatelessWidget {
  final bool income;
  final String cat;
  final String pay;
  final ValueChanged<String> onCat;
  final ValueChanged<String> onPay;
  const _Picks({required this.income, required this.cat, required this.pay, required this.onCat, required this.onPay});
  @override
  Widget build(BuildContext context) {
    final base = income ? store.inCats : store.outCats;
    final cats = [...base, if (!base.contains(cat)) cat];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in cats) Act(catIconOf(c), tr(c), on: cat == c, onTap: () => onCat(c)),
      ]),
      if (!income && store.pays.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final p in store.pays) Act(payIconOf(p), tr(p), on: pay == p, onTap: () => onPay(pay == p ? '' : p)),
        ]),
      ],
    ]);
  }
}

class MoneySheet extends StatefulWidget {
  final Money m;
  final bool isNew;
  const MoneySheet(this.m, {super.key, this.isNew = false});
  @override
  State<MoneySheet> createState() => _MoneySheetState();
}

class _MoneySheetState extends State<MoneySheet> {
  late final _amt = TextEditingController(text: editAmt(widget.m.amount));
  late final _memo = TextEditingController(text: widget.m.memo);
  late bool _income = widget.m.income;
  late String _cat = widget.m.cat;
  late String _pay = widget.m.pay;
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
    final n = parseAmt(_amt.text);
    if (n <= 0) {
      toast(context, tr('금액을 적어 주세요'));
      return;
    }
    final m = widget.m;
    m
      ..amount = n
      ..income = _income
      ..cat = _cat
      ..pay = _income ? '' : _pay
      ..memo = _memo.text.trim()
      ..day = _day;
    if (!_income) store.lastPay = _pay;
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
    return SheetBody(title: tr('가계부'), thin: _income ? tr('들어온 돈') : tr('쓴 돈'), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.remove_rounded, tr('쓴 돈'), on: !_income, onTap: () => setState(() {
              _income = false;
              _cat = store.outCats.contains('기타') ? '기타' : store.outCats.first;
            })),
        Act(Icons.add_rounded, tr('들어온 돈'), on: _income, onTap: () => setState(() {
              _income = true;
              _cat = store.inCats.isEmpty ? '기타' : store.inCats.first;
            })),
        Act(Icons.calendar_today_outlined, tr('{0}월 {1}일', [d.month, d.day]), onTap: _pickDay),
      ]),
      const SizedBox(height: 12),
      Field(controller: _amt, hint: tr('금액'), bold: true, number: true, autofocus: widget.isNew),
      const SizedBox(height: 8),
      Field(controller: _memo, hint: tr('어디에 (예: 점심)')),
      const SizedBox(height: 12),
      _Picks(income: _income, cat: _cat, pay: _pay, onCat: (c) => setState(() => _cat = c), onPay: (p) => setState(() => _pay = p)),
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

/// 가계부 설정 (가계부 안의 톱니): 예산 · 지출 분류 · 수입 분류 · 결제 수단 · 고정 지출
Future<void> openMoneySet(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const MoneySetPage()));

class MoneySetPage extends StatefulWidget {
  const MoneySetPage({super.key});
  @override
  State<MoneySetPage> createState() => _MoneySetPageState();
}

class _MoneySetPageState extends State<MoneySetPage> {
  late final _b = TextEditingController(text: editAmt(store.budget));

  @override
  void dispose() {
    _b.dispose();
    super.dispose();
  }

  void _saveBudget() {
    final v = parseAmt(_b.text);
    if (v == store.budget) return;
    store.budget = v;
    store.changed();
  }

  Widget _title(String t, String sub) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk)),
          if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(ka(sub), style: TextStyle(fontSize: 11.5, height: 1.4, color: kMute, fontWeight: FontWeight.w300))),
        ]),
      );

  // 분류 한 묶음: 줄마다 그림·이름·순서·고치기, 맨 아래 「추가」
  List<Widget> _catList(bool income) {
    final l = income ? store.inCats : store.outCats;
    void move(int i, int by) {
      final j = i + by;
      if (j < 0 || j >= l.length) return;
      setState(() => l.insert(j, l.removeAt(i)));
      store.changed();
    }

    return [
      for (var i = 0; i < l.length; i++)
        Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => openSheet(context, CatSheet(income: income, name: l[i])).then((_) => setState(() {})),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Icon(catIconOf(l[i]), size: 19, color: kInk),
                    const SizedBox(width: 12),
                    Expanded(child: Text(tr(l[i]), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                    Text(tr('{0}건', [store.moneys.where((m) => m.income == income && m.cat == l[i]).length]), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute)),
                    const SizedBox(width: 6),
                  ]),
                ),
              ),
            ),
            GestureDetector(onTap: () => move(i, -1), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: i == 0 ? kLineDark : kSub))),
            GestureDetector(onTap: () => move(i, 1), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: i == l.length - 1 ? kLineDark : kSub))),
          ]),
        ),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: Act(Icons.add_rounded, tr('분류 추가'), onTap: () => openSheet(context, CatSheet(income: income, name: '')).then((_) => setState(() {})))),
    ];
  }

  Future<void> _addPay() async {
    final v = await askText(context, tr('결제 수단'), hint: tr('예: 체크카드'));
    if (v == null || v.trim().isEmpty || store.pays.contains(v.trim())) return;
    setState(() => store.pays.add(v.trim()));
    store.changed();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        onPopInvokedWithResult: (_, __) => _saveBudget(),
        child: Scaffold(
          backgroundColor: kPaper,
          body: SafeArea(
            child: ListenableBuilder(
              listenable: store,
              builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(22, 14, 22, 40), children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(tr('가계부 설정'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -1.1, height: 1.1)),
                  const Spacer(),
                  IconButton(
                      onPressed: () {
                        _saveBudget();
                        Navigator.pop(context);
                      },
                      icon: Icon(Icons.close_rounded, color: kInk, size: 24)),
                ]),
                _title(tr('통화'), tr('처음에는 휴대폰 지역에 맞춰 잡습니다. 바꿔도 적어 둔 숫자는 그대로예요.')),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in kCurs)
                    Act(Icons.payments_outlined, '${c.sym} ${tr(c.name)}', on: store.curCode == c.code, onTap: () {
                      _saveBudget();
                      store.setCur(c.code);
                      _b.text = editAmt(store.budget);
                      setState(() {});
                    }),
                ]),
                _title(tr('한 달 예산'), tr('정해 두면 남은 돈과 하루에 쓸 수 있는 돈을 보여 드려요. 비워 두면 쓴 돈만 보입니다.')),
                Field(controller: _b, hint: cur(parseAmt(gCur.dec == 0 ? (gCur.code == 'KRW' ? '1500000' : '200000') : '2000')), bold: true, number: true),
                _title(tr('지출 분류'), tr('눌러서 이름·그림을 고치고, 화살표로 순서를 바꿉니다. 이름을 바꾸면 이미 적은 내용도 함께 바뀌어요.')),
                ..._catList(false),
                _title(tr('수입 분류'), ''),
                ..._catList(true),
                _title(tr('결제 수단'), tr('누르면 지워집니다. 가계부를 적을 때 고를 수 있어요.')),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in store.pays)
                    Act(payIconOf(p), tr(p), onTap: () async {
                      if (!await confirm(context, tr('「{0}」을(를) 지울까요?', [tr(p)]))) return;
                      setState(() => store.pays.remove(p));
                      if (store.lastPay == p) store.lastPay = '';
                      store.changed();
                    }),
                  Act(Icons.add_rounded, tr('추가'), onTap: _addPay),
                ]),
                _title(tr('고정 지출'), tr('월세·통신비처럼 매달 나가는 돈. 정한 날에 저절로 들어갑니다.')),
                Align(alignment: Alignment.centerLeft, child: Act(Icons.event_repeat_outlined, store.fixeds.isEmpty ? tr('고정 지출 넣기') : tr('고정 지출 {0}', [store.fixeds.length]), onTap: () => openSheet(context, const FixedListSheet()))),
              ]),
            ),
          ),
        ),
      );
}

/// 분류 하나 고치기·새로 만들기: 이름 + 그림
class CatSheet extends StatefulWidget {
  final bool income;
  final String name; // 빈칸이면 새로 만들기
  const CatSheet({super.key, required this.income, required this.name});
  @override
  State<CatSheet> createState() => _CatSheetState();
}

class _CatSheetState extends State<CatSheet> {
  late final _c = TextEditingController(text: widget.name.isEmpty ? '' : tr(widget.name));
  late String? _icon = store.catIcons[widget.name];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _isNew => widget.name.isEmpty;
  List<String> get _list => widget.income ? store.inCats : store.outCats;

  void _save() {
    final v = _c.text.trim();
    if (v.isEmpty) {
      toast(context, tr('이름을 적어 주세요'));
      return;
    }
    final same = !_isNew && (v == widget.name || v == tr(widget.name));
    if (!same && _list.contains(v)) {
      toast(context, tr('이미 있는 분류예요'));
      return;
    }
    var name = widget.name;
    if (_isNew) {
      _list.add(v);
      name = v;
    } else if (!same) {
      store.renameCat(widget.income, widget.name, v);
      name = v;
    }
    if (_icon != null) store.catIcons[name] = _icon!;
    store.changed();
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final n = store.moneys.where((m) => m.income == widget.income && m.cat == widget.name).length;
    if (_list.length <= 1) {
      toast(context, tr('분류는 하나 이상 있어야 해요'));
      return;
    }
    if (!await confirm(context, n == 0 ? tr('「{0}」 분류를 지울까요?', [tr(widget.name)]) : tr('「{0}」 분류를 지울까요?\n이 분류로 적은 {1}건은 그대로 남습니다.', [tr(widget.name), n]))) return;
    if (!mounted) return;
    _list.remove(widget.name);
    store.catIcons.remove(widget.name);
    store.changed();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cur = _icon == null ? catIconOf(widget.name) : kCatIconSet[_icon]!;
    return SheetBody(title: widget.income ? tr('수입 분류') : tr('지출 분류'), thin: _isNew ? tr('새로 넣기') : null, children: [
      Field(controller: _c, hint: tr('분류 이름'), bold: true, autofocus: _isNew),
      const SizedBox(height: 14),
      Text(tr('그림'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: kSub)),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final e in kCatIconSet.entries)
          GestureDetector(
            onTap: () => setState(() => _icon = e.key),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(10), border: Border.all(color: e.value == cur ? kBlue : kLineDark, width: 1)),
              child: Icon(e.value, size: 21, color: e.value == cur ? kBlue : kInk),
            ),
          ),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        if (!_isNew) ...[InkBtn(tr('지우기'), line: true, color: kRed, onTap: _delete), const SizedBox(width: 10)],
        Expanded(child: InkBtn(tr('저장'), onTap: _save)),
      ]),
    ]);
  }
}

/// 고정 지출 목록
class FixedListSheet extends StatelessWidget {
  const FixedListSheet({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final list = [...store.fixeds]..sort((a, b) => a.day.compareTo(b.day));
          final sum = list.where((f) => !f.income).fold<int>(0, (s, f) => s + f.amount);
          return SheetBody(title: tr('고정 지출'), thin: list.isEmpty ? null : tr('매달 {0}', [won(sum)]), children: [
            Text(ka(tr('월세·통신비·보험처럼 매달 나가는 돈을 넣어 두세요. 정한 날이 되면 가계부에 저절로 들어갑니다.')), style: TextStyle(fontSize: 12, height: 1.45, color: kSub, fontWeight: FontWeight.w300)),
            const SizedBox(height: 8),
            for (final f in list)
              GestureDetector(
                onTap: () => openSheet(context, FixedSheet(f)),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
                  child: Row(children: [
                    SizedBox(width: 52, child: Text(tr('{0}일', [f.day]), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk))),
                    Expanded(child: Text(f.memo.isEmpty ? tr(f.cat) : f.memo, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                    Text('${f.income ? '+' : '-'}${won(f.amount)}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: f.income ? kBlue : kInk)),
                  ]),
                ),
              ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: InkBtn(tr('고정 지출 넣기'), onTap: () => openSheet(context, FixedSheet(Fixed(id: store.newId(), memo: '', amount: 0, cat: store.outCats.contains('생활') ? '생활' : store.outCats.first, pay: store.lastPay, day: 1), isNew: true)))),
            ]),
          ]);
        },
      );
}

class FixedSheet extends StatefulWidget {
  final Fixed f;
  final bool isNew;
  const FixedSheet(this.f, {super.key, this.isNew = false});
  @override
  State<FixedSheet> createState() => _FixedSheetState();
}

class _FixedSheetState extends State<FixedSheet> {
  late final _amt = TextEditingController(text: editAmt(widget.f.amount));
  late final _memo = TextEditingController(text: widget.f.memo);
  late bool _income = widget.f.income;
  late String _cat = widget.f.cat;
  late String _pay = widget.f.pay;
  late int _day = widget.f.day;

  @override
  void dispose() {
    _amt.dispose();
    _memo.dispose();
    super.dispose();
  }

  void _save() {
    final n = parseAmt(_amt.text);
    if (n <= 0) {
      toast(context, tr('금액을 적어 주세요'));
      return;
    }
    final f = widget.f;
    f
      ..amount = n
      ..income = _income
      ..cat = _cat
      ..pay = _income ? '' : _pay
      ..memo = _memo.text.trim()
      ..day = _day;
    if (widget.isNew) store.fixeds.add(f);
    store.changed();
    store.applyFixed();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SheetBody(title: tr('고정 지출'), thin: tr('매달 {0}일', [_day]), children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          Act(Icons.remove_rounded, tr('쓴 돈'), on: !_income, onTap: () => setState(() {
                _income = false;
                _cat = store.outCats.contains('생활') ? '생활' : store.outCats.first;
              })),
          Act(Icons.add_rounded, tr('들어온 돈'), on: _income, onTap: () => setState(() {
                _income = true;
                _cat = store.inCats.isEmpty ? '기타' : store.inCats.first;
              })),
        ]),
        const SizedBox(height: 12),
        Field(controller: _memo, hint: tr('이름 (예: 월세)'), autofocus: widget.isNew),
        const SizedBox(height: 8),
        Field(controller: _amt, hint: tr('금액'), bold: true, number: true),
        const SizedBox(height: 12),
        Text(tr('매달 며칠'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: kSub)),
        const SizedBox(height: 6),
        SizedBox(
          height: 34,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var d = 1; d <= 31; d++)
              GestureDetector(
                onTap: () => setState(() => _day = d),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 34,
                  margin: const EdgeInsets.only(right: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _day == d ? kInk : kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: _day == d ? kInk : kLineDark, width: 1)),
                  child: Text('$d', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13, fontWeight: _day == d ? FontWeight.w700 : FontWeight.w400, color: _day == d ? kOnInk : kInk)),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        _Picks(income: _income, cat: _cat, pay: _pay, onCat: (c) => setState(() => _cat = c), onPay: (p) => setState(() => _pay = p)),
        const SizedBox(height: 18),
        Row(children: [
          if (!widget.isNew) ...[
            InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
              store.fixeds.remove(widget.f);
              store.changed();
              Navigator.pop(context);
            }),
            const SizedBox(width: 10),
          ],
          Expanded(child: InkBtn(tr('저장'), onTap: _save)),
        ]),
      ]);
}
