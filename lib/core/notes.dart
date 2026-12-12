// 알림 맞추기 — 자료가 바뀔 때마다 예약을 통째로 다시 건다
// 일정(미리 + 제시간) · 기념일(며칠 전 + 그날 아침 9시) · 알람 · 아침 보고(앞으로 7일 치를 미리 써 둔다)
// 잠가 둔 기능은 알림에 내용을 적지 않고 건수만 알린다.
import 'dart:async';

import 'notify.dart';
import 'store.dart';

Timer? _t;
bool _asked = false;

int _nid(String id, [int add = 0]) => ((id.hashCode & 0x0fffffff) * 8 + add) & 0x7fffffff;
const _briefId = 2100000000; // 아침 보고 번호 (+0 … +6)
const _weighId = 2100000010; // 아침 몸무게 알림 번호 (+0 … +6)

void syncNotesSoon() {
  if (!canNotify) return;
  _t?.cancel();
  _t = Timer(const Duration(milliseconds: 900), syncNotes);
}

/// 「1시간 전」「30분 전」
String leadLabel(int min) => min >= 60 && min % 60 == 0 ? tr('{0}시간 전', [min ~/ 60]) : tr('{0}분 전', [min]);

/// 그날 아침 보고 (제목, 내용). 알릴 것이 없으면 null.
(String, String)? briefOf(DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  final parts = <String>[];
  if (store.uses('cal')) {
    final n = store.plansOn(ymd(d)).length;
    if (n > 0) parts.add(tr('일정 {0}건', [n]));
  }
  if (store.uses('todo')) {
    final n = store.todos.where((t) => !t.done).length;
    final late = store.todos.where((t) => !t.done && t.day.isNotEmpty && t.day.compareTo(ymd(d)) < 0).length;
    if (late > 0) parts.add(tr('밀린 일 {0}건', [late]));
    if (n - late > 0) parts.add(tr('할 일 {0}건', [n - late]));
  }
  if (store.uses('dday')) {
    final hide = store.lockedCfg('dday');
    final today = <String>[];
    final tomorrow = <String>[];
    // 그 전날 기준으로 「다음에 돌아오는 날」을 구해야 그날 것이 잡힌다
    final from = d.subtract(const Duration(days: 1));
    for (final a in store.annivs) {
      final nx = a.next(from);
      final diff = DateTime(nx.year, nx.month, nx.day).difference(d).inDays;
      if (diff == 0) today.add(a.title);
      if (diff == 1) tomorrow.add(a.title);
    }
    if (today.isNotEmpty) parts.add(hide ? tr('오늘 기념일') : tr('오늘 {0}', [today.join(', ')]));
    if (tomorrow.isNotEmpty) parts.add(hide ? tr('내일 기념일') : tr('내일 {0}', [tomorrow.join(', ')]));
  }
  if (parts.isEmpty) return null;
  return (tr('오늘 · {0} {1}일 {2}', [monthName(d.month), d.day, wkLong(d)]), parts.join(' · '));
}

Future<void> syncNotes() async {
  if (!canNotify) return;
  try {
    final now = DateTime.now();
    final plans = store.plans.where((p) => p.time.contains(':')).toList()..sort((a, b) => '${a.day} ${a.time}'.compareTo('${b.day} ${b.time}'));
    final alarms = store.alarms.where((a) => a.on).toList();
    final any = plans.isNotEmpty || alarms.isNotEmpty || store.annivs.isNotEmpty || (store.brief && (store.plans.isNotEmpty || store.todos.any((t) => !t.done))) || (store.careRemind && store.uses('care'));
    if (any && !_asked) {
      _asked = true;
      await askNotePermission();
    }
    await cancelAllNotes();
    final hidePlan = store.lockedCfg('cal');
    final hideDay = store.lockedCfg('dday');
    var n = 0;
    for (final p in plans) {
      final d = parseYmd(p.day);
      final s = p.time.split(':');
      final at = DateTime(d.year, d.month, d.day, int.tryParse(s[0]) ?? 9, int.tryParse(s[1]) ?? 0);
      if (!at.isAfter(now)) continue;
      if (++n > 25) break; // 휴대폰 예약 개수 한도를 넘지 않게 (한 일정에 두 번까지 알린다)
      final body = hidePlan ? tr('일정이 있어요') : p.title;
      await scheduleNote(_nid(p.id), at, tr('일정 {0}', [p.time]), body);
      if (store.planLead > 0) {
        await scheduleNote(_nid(p.id, 1), at.subtract(Duration(minutes: store.planLead)), tr('{0} · 일정 {1}', [leadLabel(store.planLead), p.time]), body);
      }
    }
    for (final a in store.annivs) {
      final d = a.next(now);
      final at = DateTime(d.year, d.month, d.day, 9);
      final body = hideDay ? tr('기념일이 있어요') : a.title;
      if (at.isAfter(now)) await scheduleNote(_nid(a.id), at, tr('오늘은 기념일'), body);
      if (store.annivLead > 0) {
        await scheduleNote(_nid(a.id, 1), at.subtract(Duration(days: store.annivLead)), tr('{0}일 뒤 기념일', [store.annivLead]), body);
      }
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
    // 아침 보고: 앞으로 7일 치를 미리 써 둔다 (앱을 며칠 안 열어도 오도록). 알릴 것이 없는 날은 건너뛴다.
    if (store.brief) {
      for (var i = 0; i < 7; i++) {
        final d = DateTime(now.year, now.month, now.day + i, store.briefAt ~/ 60, store.briefAt % 60);
        if (!d.isAfter(now)) continue;
        final b = briefOf(d);
        if (b == null) continue;
        await scheduleNote(_briefId + i, d, b.$1, b.$2);
      }
    }
    // 나의 관리 — 아침 몸무게 알림 (대표님 12-03): 앞으로 7일, 이미 잰 날은 건너뜀
    if (store.careRemind && store.uses('care')) {
      for (var i = 0; i < 7; i++) {
        final d = DateTime(now.year, now.month, now.day + i, store.careRemindAt ~/ 60, store.careRemindAt % 60);
        if (!d.isAfter(now)) continue;
        if ((store.cares[ymd(d)]?.w ?? 0) > 0) continue;
        await scheduleNote(_weighId + i, d, tr('공복 몸무게 잴 시간'), tr('먹기 전에 재서 나의 관리에 적어 두세요'));
      }
    }
  } catch (_) {}
}
