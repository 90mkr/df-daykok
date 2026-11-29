// 여러 달 달력 — 홈의 달력 아이콘을 누르면 창으로 떠서 여섯 달을 한 번에 본다 (대표님 11-30).
import 'package:flutter/material.dart';

import '../core/feature.dart';
import '../core/store.dart';
import '../core/theme.dart';

Future<void> openMonths(BuildContext context) => showDialog(
      context: context,
      barrierColor: kInk.withValues(alpha: 0.16),
      builder: (_) => const _Months(),
    );

class _Months extends StatefulWidget {
  const _Months();
  @override
  State<_Months> createState() => _MonthsState();
}

class _MonthsState extends State<_Months> {
  static const _n = 6; // 한 번에 보이는 달 수
  late DateTime _from; // 첫 달의 1일

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _from = DateTime(n.year, n.month, 1);
  }

  void _move(int d) => setState(() => _from = DateTime(_from.year, _from.month + d * _n, 1));

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final plans = <String>{for (final p in store.plans) p.day};
    final last = DateTime(_from.year, _from.month + _n - 1, 1);
    final here = _from.year == now.year && _from.month == now.month;
    return Dialog(
      backgroundColor: kPaper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: kLineDark, width: 1)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            // 머리: 기간 + 앞뒤로 넘기기 + 닫기
            Row(children: [
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '${_from.year}. ${_from.month}', style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                    TextSpan(text: '  –  ${last.year == _from.year ? '' : '${last.year}. '}${last.month}', style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                  ]),
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 18, letterSpacing: -0.4),
                ),
              ),
              if (!here) _Btn(child: Text(tr('오늘'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: kSub)), onTap: () => setState(() => _from = DateTime(now.year, now.month, 1))),
              _Btn(child: Icon(Icons.chevron_left_rounded, size: 22, color: kInk), onTap: () => _move(-1)),
              _Btn(child: Icon(Icons.chevron_right_rounded, size: 22, color: kInk), onTap: () => _move(1)),
              _Btn(child: Icon(Icons.close_rounded, size: 19, color: kSub), onTap: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 10),
            for (var r = 0; r < _n; r += 2) ...[
              if (r > 0) const SizedBox(height: 16),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _Mini(DateTime(_from.year, _from.month + r, 1), now, plans)),
                const SizedBox(width: 18),
                Expanded(child: _Mini(DateTime(_from.year, _from.month + r + 1, 1), now, plans)),
              ]),
            ],
            const SizedBox(height: 14),
            // 점의 뜻 + 일정으로 가기
            Row(children: [
              _Dot(kBlue),
              const SizedBox(width: 5),
              Text(tr('일정'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kSub)),
              const SizedBox(width: 12),
              _Dot(kRed),
              const SizedBox(width: 5),
              Text(tr('기념일'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kSub)),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  jumpTo('cal');
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text('${tr('일정 열기')}  ›', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: kInk))),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _Btn({required this.child, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6), child: child));
}

class _Dot extends StatelessWidget {
  final Color c;
  const _Dot(this.c);
  @override
  Widget build(BuildContext context) => Container(width: 4.5, height: 4.5, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

/// 작은 한 달
class _Mini extends StatelessWidget {
  final DateTime month;
  final DateTime now;
  final Set<String> plans;
  const _Mini(this.month, this.now, this.plans);

  @override
  Widget build(BuildContext context) {
    final lead = month.weekday % 7; // 일요일부터
    final days = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + days) / 7).ceil();
    final thisMonth = month.year == now.year && month.month == now.month;
    TextStyle st(Color c, [FontWeight w = FontWeight.w400]) => TextStyle(fontSize: 11, height: 1.0, fontWeight: w, color: c, letterSpacing: -0.3);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.only(left: 3, bottom: 6),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: monthName(month.month), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: thisMonth ? kBlue : kInk)),
            if (month.month == 1 || month.year != now.year) TextSpan(text: '  ${month.year}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w300, color: kMute)),
          ]),
          textScaler: TextScaler.noScaling,
        ),
      ),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(
              child: Builder(builder: (_) {
                final d = r * 7 + c - lead + 1;
                if (d < 1 || d > days) return const SizedBox(height: 23);
                final day = DateTime(month.year, month.month, d);
                final isToday = thisMonth && d == now.day;
                final hasPlan = plans.contains(ymd(day));
                final hasAnn = store.annivsOn(day).isNotEmpty;
                return SizedBox(
                  height: 23,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 19,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: isToday ? BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(5)) : null,
                      child: Text('$d', textScaler: TextScaler.noScaling, style: st(isToday ? kOnInk : (c == 0 ? kRed : (c == 6 ? kBlue : kInk)), isToday || hasPlan || hasAnn ? FontWeight.w700 : FontWeight.w400)),
                    ),
                    const SizedBox(height: 1.5),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      if (hasPlan) _Dot(kBlue),
                      if (hasPlan && hasAnn) const SizedBox(width: 2),
                      if (hasAnn) _Dot(kRed),
                      if (!hasPlan && !hasAnn) const SizedBox(height: 4.5),
                    ]),
                  ]),
                );
              }),
            ),
        ]),
    ]);
  }
}
