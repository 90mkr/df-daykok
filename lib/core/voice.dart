// 말로 적기 — 휴대폰·크롬의 음성 인식을 빌려 쓴다 (대표님 11-29: 음성으로 메모 입력)
import 'package:speech_to_text/speech_to_text.dart';

import 'l10n.dart';

class Voice {
  static final _stt = SpeechToText();
  static bool _ready = false;
  static void Function()? _onStop;

  static bool get listening => _stt.isListening;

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
      await _stt.listen(onResult: (r) => onWords(r.recognizedWords), localeId: isKo ? 'ko_KR' : 'en_US');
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
