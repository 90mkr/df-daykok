// 알림 맞추기 — 자료가 바뀔 때마다 예약을 통째로 다시 건다 (일정 시간 · 기념일 아침 9시 · 알람)
import 'dart:async';

import 'notify.dart';
import 'store.dart';

Timer? _t;
bool _asked = false;

int _nid(String id, [int add = 0]) => ((id.hashCode & 0x0fffffff) * 8 + add) & 0x7fffffff;

void syncNotesSoon() {
  if (!canNotify) return;
  _t?.cancel();
  _t = Timer(const Duration(milliseconds: 900), syncNotes);
}

Future<void> syncNotes() async {
  if (!canNotify) return;
  try {
    final now = DateTime.now();
    final plans = store.plans.where((p) => p.time.contains(':')).toList();
    final alarms = store.alarms.where((a) => a.on).toList();
    final any = plans.isNotEmpty || alarms.isNotEmpty || store.annivs.isNotEmpty;
    if (any && !_asked) {
      _asked = true;
      await askNotePermission();
    }
    await cancelAllNotes();
    var n = 0;
    for (final p in plans) {
      final d = parseYmd(p.day);
      final s = p.time.split(':');
      final at = DateTime(d.year, d.month, d.day, int.tryParse(s[0]) ?? 9, int.tryParse(s[1]) ?? 0);
      if (!at.isAfter(now)) continue;
      if (++n > 40) break; // 휴대폰 예약 개수 한도를 넘지 않게
      await scheduleNote(_nid(p.id), at, tr('일정 {0}', [p.time]), p.title);
    }
    for (final a in store.annivs) {
      final d = a.next(now);
      final at = DateTime(d.year, d.month, d.day, 9);
      if (!at.isAfter(now)) continue;
      await scheduleNote(_nid(a.id), at, tr('오늘은 기념일'), a.title);
    }
    for (final a in alarms) {
      final title = a.label.isEmpty ? tr('알람 {0}', [a.time]) : a.label;
      if (a.days.isEmpty || a.days.length == 7) {
        await scheduleRepeat(_nid(a.id), a.hour, a.min, null, title, a.time);
      } else {
        for (final w in a.days) {
          await scheduleRepeat(_nid(a.id, w), a.hour, a.min, w, title, a.time);
        }
      }
    }
  } catch (_) {}
}
