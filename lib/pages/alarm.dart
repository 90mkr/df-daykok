// 알람 — 앱 알림(몇 분 늦을 수 있음) + 꼭 울려야 하면 휴대폰 시계 알람에도 넣기
import 'package:flutter/material.dart';

import '../core/notify.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class AlarmPage extends StatelessWidget {
  const AlarmPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final list = List<Alarm>.from(store.alarms)..sort((a, b) => (a.hour * 60 + a.min).compareTo(b.hour * 60 + b.min));
          final on = list.where((a) => a.on).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('알람'), thin: on == 0 ? tr('모두 꺼짐') : tr('{0}개 켜짐', [on])),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => openSheet(context, const AlarmSheet()),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLineDark, width: 1)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(children: [
                    Icon(Icons.add_rounded, size: 18, color: kInk),
                    SizedBox(width: 8),
                    Text(tr('알람 추가'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3)),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              if (list.isEmpty) Empty(tr('시간과 요일을 정해 두면\n그때 알려 드려요.')),
              for (final a in list)
                Container(
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
                  child: Row(children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => openSheet(context, AlarmSheet(a: a)),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(a.time, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 32, fontWeight: a.on ? FontWeight.w700 : FontWeight.w300, color: a.on ? kInk : kMute, height: 1, letterSpacing: -1.2)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(ka(a.label.isEmpty ? a.daysText : '${a.label} · ${a.daysText}'),
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: a.on ? kSub : kMute, letterSpacing: -0.2)),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    Toggle(
                        on: a.on,
                        onTap: () {
                          a.on = !a.on;
                          store.changed();
                        }),
                  ]),
                ),
              const SizedBox(height: 18),
              Text(tr('앱 알림은 휴대폰 절전 상태에 따라 몇 분 늦을 수 있어요.\n꼭 울려야 하는 알람은 알람을 눌러 「시계 알람에도 넣기」를 해 두세요.'), style: TextStyle(fontSize: 12, height: 1.5, color: kMute, fontWeight: FontWeight.w300)),
            ],
          );
        },
      );
}

class AlarmSheet extends StatefulWidget {
  final Alarm? a;
  const AlarmSheet({super.key, this.a});
  @override
  State<AlarmSheet> createState() => _AlarmSheetState();
}

class _AlarmSheetState extends State<AlarmSheet> {
  late final _c = TextEditingController(text: widget.a?.label ?? '');
  late int _h = widget.a?.hour ?? 7;
  late int _m = widget.a?.min ?? 0;
  late final List<int> _days = List<int>.from(widget.a?.days ?? const []);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _h, minute: _m), helpText: tr('몇 시에 알릴까요?'));
    if (t == null || !mounted) return;
    setState(() {
      _h = t.hour;
      _m = t.minute;
    });
  }

  void _save() {
    final a = widget.a;
    if (a == null) {
      store.alarms.add(Alarm(id: store.newId(), hour: _h, min: _m, label: _c.text.trim(), days: _days, on: true));
    } else {
      a.hour = _h;
      a.min = _m;
      a.label = _c.text.trim();
      a.days = _days;
      a.on = true;
    }
    store.changed();
    Navigator.pop(context);
  }

  Future<void> _toClock() async {
    // 안드로이드 시계 요일 값: 1=일 2=월 … 7=토
    final days = [for (final d in _days) d == 7 ? 1 : d + 1];
    final ok = await setPhoneAlarm(_h, _m, _c.text.trim(), days);
    if (!mounted) return;
    if (!ok) toast(context, tr('이 기기에서는 시계 알람을 열 수 없어요'));
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    return SheetBody(title: tr('알람'), thin: a == null ? tr('새로 넣기') : null, children: [
      GestureDetector(
        onTap: _pick,
        behavior: HitTestBehavior.opaque,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${two(_h)}:${two(_m)}', textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w700, color: kInk, height: 1, letterSpacing: -2)),
          const SizedBox(width: 10),
          Padding(padding: EdgeInsets.only(bottom: 6), child: Text(tr('눌러서 시간 바꾸기'), style: TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300))),
        ]),
      ),
      const SizedBox(height: 14),
      Field(controller: _c, hint: tr('이름 (예: 약 먹기)')),
      const SizedBox(height: 12),
      Row(children: [
        for (var d = 1; d <= 7; d++)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d)),
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _days.contains(d) ? kInk : Colors.white,
                  border: Border(
                    top: BorderSide(color: _days.contains(d) ? kInk : kLineDark, width: 1),
                    bottom: BorderSide(color: _days.contains(d) ? kInk : kLineDark, width: 1),
                    right: BorderSide(color: _days.contains(d) ? kInk : kLineDark, width: 1),
                    left: d == 1 ? BorderSide(color: _days.contains(d) ? kInk : kLineDark, width: 1) : BorderSide.none,
                  ),
                ),
                child: Text(tr(kWeek[d - 1]), style: TextStyle(fontSize: 13, fontWeight: _days.contains(d) ? FontWeight.w700 : FontWeight.w400, color: _days.contains(d) ? Colors.white : kInk)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 8),
      Text(_days.isEmpty || _days.length == 7 ? tr('요일을 고르지 않으면 매일 알려 드려요.') : tr('고른 요일에만 알려 드려요.'), style: const TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300)),
      const SizedBox(height: 12),
      Act(Icons.alarm_rounded, tr('시계 알람에도 넣기 (확실히 울림)'), onTap: _toClock),
      const SizedBox(height: 16),
      Row(children: [
        if (a != null) ...[
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
            store.alarms.removeWhere((e) => e.id == a.id);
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
