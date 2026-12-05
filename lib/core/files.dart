// 아임노트 전용 폴더 (대표님 12-03) — 백업 파일은 휴대폰 「다운로드/ImNote」 폴더에 바로 저장하고,
// 복구할 때 파일 창이 그 폴더를 바로 연다. 안드로이드 앱에서만 (크롬 미리보기는 예전처럼 공유 창·파일 창).
// 안드로이드 쪽 코드: tool/native/MainActivity.kt
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _ch = MethodChannel('daykok/files');

/// 폴더 이름 (어느 나라든 같은 이름 — 표지 글자처럼 영문)
const kAppFolder = 'ImNote';

bool get hasAppFolder => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// 전용 폴더에 저장. 되면 그 파일 주소, 안 되면 null
Future<String?> saveToAppFolder(String name, Uint8List bytes) async {
  if (!hasAppFolder) return null;
  try {
    return await _ch.invokeMethod<String>('save', {'name': name, 'bytes': bytes});
  } catch (_) {
    return null;
  }
}

/// 이 앱이 저장한 파일 지우기 (매주 자동 백업은 최근 4개만 남김)
Future<bool> deleteAppFile(String uri) async {
  if (!hasAppFolder) return false;
  try {
    return await _ch.invokeMethod<bool>('delete', {'uri': uri}) ?? false;
  } catch (_) {
    return false;
  }
}

/// 백업을 바로 넘길 앱 (대표님 12-05: 고르면 그 앱이 바로 열리게)
const kPkgDrive = 'com.google.android.apps.docs';
const kPkgMybox = 'com.nhn.android.ndrive';
const kPkgKakao = 'com.kakao.talk';

/// 앱이 깔려 있나. 알 수 없으면 빈 표
Future<Map<String, bool>> appsInstalled(List<String> pkgs) async {
  if (!hasAppFolder) return const {};
  try {
    final r = await _ch.invokeMethod<Map<Object?, Object?>>('has', {'pkgs': pkgs});
    return {for (final e in (r ?? const {}).entries) '${e.key}': e.value == true};
  } catch (_) {
    return const {};
  }
}

/// 저장한 파일을 그 앱으로 바로 넘김. 앱이 열리면 true
Future<bool> sendToApp(String uri, String pkg) async {
  if (!hasAppFolder) return false;
  try {
    return await _ch.invokeMethod<String>('send', {'uri': uri, 'pkg': pkg}) == 'ok';
  } catch (_) {
    return false;
  }
}

class FolderFile {
  final String uri;
  final String name;
  final int at; // ms
  final int size;
  const FolderFile(this.uri, this.name, this.at, this.size);
}

/// 전용 폴더에 이 앱이 저장해 둔 백업들 (새것부터). 앱을 지웠다 다시 깔면 예전 파일은 안 보일 수 있음 → 파일 창으로
Future<List<FolderFile>> listAppFolder() async {
  if (!hasAppFolder) return const [];
  try {
    final r = await _ch.invokeMethod<List<Object?>>('list');
    return [
      for (final e in r ?? const <Object?>[])
        if (e is Map) FolderFile('${e['uri']}', '${e['name']}', (e['at'] as num?)?.toInt() ?? 0, (e['size'] as num?)?.toInt() ?? 0),
    ];
  } catch (_) {
    return const [];
  }
}

Future<Uint8List?> readAppFile(String uri) async {
  try {
    return await _ch.invokeMethod<Uint8List>('read', {'uri': uri});
  } catch (_) {
    return null;
  }
}

/// 파일 창을 전용 폴더에서 열어 한 개 고르기. (true, 내용) · 취소면 (true, null) · 이 기능이 없으면 (false, null)
Future<(bool, Uint8List?)> pickFromAppFolder() async {
  if (!hasAppFolder) return (false, null);
  try {
    final b = await _ch.invokeMethod<Uint8List>('pick');
    return (true, b);
  } on MissingPluginException {
    return (false, null);
  } catch (_) {
    return (false, null);
  }
}
