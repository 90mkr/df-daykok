// 말로 적기 — 휴대폰·크롬의 음성 인식을 빌려 쓴다 (대표님 11-29: 음성으로 메모 입력)
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:speech_to_text/speech_to_text.dart';

import 'l10n.dart';

class Voice {
  static final _stt = SpeechToText();
  static bool _ready = false;
  static void Function()? _onStop;

  static bool get listening => _stt.isListening;

  static final _found = <String, String>{};

  /// 앱 언어로 받아 적을 음성 인식 언어 이름.
  /// 휴대폰마다 이름 모양이 달라(ko_KR · ko-KR) 맞지 않으면 휴대폰 기본 언어(영어일 수 있음)로 받아 적힌다 (대표님 11-30: 말로 하니 영어로 들어감).
  /// 그래서 휴대폰이 가진 목록에서 직접 찾아 그 이름을 그대로 넘긴다.
  static Future<String> _locale() async {
    final want = isKo ? 'ko' : 'en';
    final hit = _found[want];
    if (hit != null) return hit;
    var id = isKo ? 'ko_KR' : 'en_US';
    try {
      final list = await _stt.locales();
      String norm(String v) => v.toLowerCase().replaceAll('-', '_');
      final exact = list.where((l) => norm(l.localeId) == norm(id));
      final same = list.where((l) => norm(l.localeId) == want || norm(l.localeId).startsWith('${want}_'));
      if (exact.isNotEmpty) {
        id = exact.first.localeId;
      } else if (same.isNotEmpty) {
        id = same.first.localeId;
      }
    } catch (_) {}
    // 크롬(웹)은 ko_KR 을 못 알아듣고 영어로 받아 적음 — ko-KR 꼴로 (대표님 12-13 밤)
    if (kIsWeb) id = id.replaceAll('_', '-');
    return _found[want] = id;
  }

  /// 듣기 시작. 쓸 수 없는 기기면 false.
  static Future<bool> start({required void Function(String words) onWords, required void Function() onStop}) async {
    try {
      _onStop = onStop;
      if (!_ready) {
        _ready = await _stt.initialize(
          onStatus: (s) {
            if (s == 'done' || s == 'notListening') _onStop?.call();
          },
          onError: (_) => _onStop?.call(),
        );
      }
      if (!_ready) return false;
      await _stt.listen(onResult: (r) => onWords(r.recognizedWords), localeId: await _locale());
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
