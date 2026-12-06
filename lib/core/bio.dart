// 지문(생체) 잠금 풀기 (대표님 12-06: 참고 앱처럼 지문으로도) — 비밀번호 네 자리는 그대로 두고, 지문은 「빨리 푸는 길」.
// 휴대폰 앱에서만 (크롬 미리보기는 없음). 잠금 설정을 바꾸는 일은 늘 비밀번호로만 묻는다.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';

import 'store.dart';

final _la = LocalAuthentication();

/// 이 휴대폰에 지문(얼굴 등)이 등록돼 있나
Future<bool> bioAvailable() async {
  if (kIsWeb) return false;
  try {
    return await _la.isDeviceSupported() && (await _la.getAvailableBiometrics()).isNotEmpty;
  } catch (_) {
    return false;
  }
}

/// 지문으로 확인. 맞으면 true
Future<bool> bioAuth() async {
  if (kIsWeb) return false;
  try {
    return await _la.authenticate(
      localizedReason: tr('지문으로 잠금을 풀어요'),
      options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
    );
  } catch (_) {
    return false;
  }
}
