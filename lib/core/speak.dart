// 음성 안내 — 휴대폰에 들어 있는 「읽어 주기」로 글자를 소리 내어 읽는다 (대표님 11-30).
// 유료 서비스·인터넷 없이. 기본은 꺼짐. 잠근 기능과 보관함은 어떤 경우에도 읽지 않는다.
// 앱이 켜져 있을 때만 읽는다 (앱이 꺼진 채 정한 시각에 읽기 · 이어폰 연결 때만 읽기 · 무음/통화 가리기는 다음 단계).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'store.dart';

class Speak {
  static final _tts = FlutterTts();
  static bool _ready = false;
  static bool? _hasVoice;
  static final speaking = ValueNotifier<bool>(false);
  static Timer? _timer;

  static String get _lang => isKo ? 'ko-KR' : 'en-US';
  static const _rates = [0.36, 0.5, 0.66]; // 느리게 · 보통 · 빠르게

  static Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    try {
      _tts.setCompletionHandler(() => speaking.value = false);
      _tts.setCancelHandler(() => speaking.value = false);
      _tts.setErrorHandler((_) => speaking.value = false);
    } catch (_) {}
  }

  /// 이 언어로 읽어 줄 목소리가 휴대폰에 있는가
  static Future<bool> hasVoice({bool again = false}) async {
    if (_hasVoice != null && !again) return _hasVoice!;
    try {
      await _init();
      final r = await _tts.isLanguageAvailable(_lang);
      _hasVoice = r == true || r == 1;
    } catch (_) {
      _hasVoice = false;
    }
    return _hasVoice!;
  }

  /// 휴대폰에 든 한국어 목소리 목록 (이름·언어). 고른 목소리가 없으면 휴대폰 기본을 쓴다.
  static Future<List<Map<String, String>>> koVoices() async {
    try {
      await _init();
      final all = await _tts.getVoices;
      final list = <Map<String, String>>[];
      for (final v in (all is List ? all : const [])) {
        if (v is! Map) continue;
        final name = '${v['name'] ?? ''}';
        final loc = '${v['locale'] ?? ''}';
        if (name.isNotEmpty && loc.toLowerCase().startsWith('ko')) list.add({'name': name, 'locale': loc});
      }
      list.sort((a, b) => a['name']!.compareTo(b['name']!));
      return list;
    } catch (_) {
      return [];
    }
  }

  /// 읽기. 음성 안내를 꺼 두었거나 목소리가 없으면 아무 일도 하지 않는다.
  static Future<bool> say(String text) async {
    final t = text.trim();
    if (!store.voice || t.isEmpty) return false;
    try {
      if (!await hasVoice()) return false;
      await _tts.stop();
      await _tts.setLanguage(_lang);
      if (isKo && store.voiceName.isNotEmpty) {
        try {
          await _tts.setVoice({'name': store.voiceName, 'locale': store.voiceLocale.isEmpty ? 'ko-KR' : store.voiceLocale});
        } catch (_) {}
      }
      await _tts.setSpeechRate(_rates[store.voiceRate.clamp(0, 2)]);
      speaking.value = true;
      await _tts.speak(t);
      return true;
    } catch (_) {
      speaking.value = false;
      return false;
    }
  }

  /// 멈추기 (화면을 누르면 바로)
  static void stop() {
    if (!speaking.value) return;
    speaking.value = false;
    try {
      _tts.stop();
    } catch (_) {}
  }

  /// 아침 보고로 읽을 글. 잠근 것은 넣지 않는다. 읽을 것이 없으면 빈 글.
  static String briefText(DateTime now) {
    final parts = <String>[];
    final plans = store.uses('cal') ? store.plansOn(ymd(now)) : const <Plan>[];
    final todos = store.uses('todo') ? store.todos.where((t) => !t.done).length : 0;
    if (plans.isEmpty && todos == 0) return '';
    if (plans.isNotEmpty && todos > 0) {
      parts.add(tr('오늘 일정 {0}건, 할 일 {1}건입니다.', [plans.length, todos]));
    } else if (plans.isNotEmpty) {
      parts.add(tr('오늘 일정 {0}건입니다.', [plans.length]));
    } else {
      parts.add(tr('오늘 할 일 {0}건입니다.', [todos]));
    }
    if (!store.lockedCfg('cal')) {
      for (final p in plans) {
        parts.add(p.time.contains(':') ? '${clock(p.time)}, ${p.title}.' : '${p.title}.');
      }
    }
    return parts.join(' ');
  }

  /// 「14:30」 → 「14시 30분」
  static String clock(String hm) {
    final s = hm.split(':');
    final h = int.tryParse(s[0]) ?? 0;
    final m = s.length > 1 ? int.tryParse(s[1]) ?? 0 : 0;
    return m == 0 ? tr('{0}시', [h]) : tr('{0}시 {1}분', [h, m]);
  }

  static String alarmText(Alarm a) => a.label.isEmpty ? tr('{0} 알람입니다.', [clock(a.time)]) : tr('{0} {1}입니다.', [clock(a.time), a.label]);

  /// 앱이 켜져 있는 동안: 아침 보고 시각·알람 시각이 되면 읽는다. 자료가 바뀌거나 앱으로 돌아올 때마다 다시 맞춘다.
  static void arm() {
    _timer?.cancel();
    if (!store.voice || (!store.voiceBrief && !store.voiceAlarm)) return;
    final now = DateTime.now();
    DateTime? at;
    String Function()? what;
    if (store.voiceBrief && store.brief) {
      var b = DateTime(now.year, now.month, now.day, store.briefAt ~/ 60, store.briefAt % 60);
      // 오늘 아침 보고 시각이 지났고 아직 안 읽었으면(정오 전까지) 앱을 연 지금 읽는다
      if (!b.isAfter(now) && now.hour < 12 && store.briefRead != ymd(now)) {
        b = now.add(const Duration(seconds: 2));
      } else if (!b.isAfter(now)) {
        b = b.add(const Duration(days: 1));
      }
      at = b;
      what = () {
        store.markBriefRead(ymd(DateTime.now()));
        return briefText(DateTime.now());
      };
    }
    if (store.voiceAlarm && !store.lockedCfg('alarm')) {
      for (final a in store.alarms.where((a) => a.on)) {
        final n = a.nextAt(now);
        if (at == null || n.isBefore(at)) {
          at = n;
          what = () => alarmText(a);
        }
      }
    }
    if (at == null || what == null) return;
    final wait = at.difference(now);
    if (wait.inHours > 20) return; // 너무 먼 것은 다음에 다시 맞출 때
    final w = what;
    _timer = Timer(wait.isNegative ? Duration.zero : wait, () async {
      await say(w());
      Timer(const Duration(seconds: 61), arm);
    });
  }
}
