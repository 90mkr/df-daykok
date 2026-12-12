// 백업 파일 만들기·읽기 (대표님 11-30: 이 앱은 개인 자료라 저장·복구가 가장 중요).
// 파일 하나(moabiz_날짜.json)에 적어 둔 것 전체 + 사진·필기·명함 로고를 묶는다.
// 비밀번호를 걸면 내용을 섞어서(암호화) 남이 파일을 열어 봐도 읽을 수 없다. 그 비밀번호를 잊으면 아무도 못 연다.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'att.dart';
import 'blob.dart';
import 'files.dart';
import 'store.dart';

const _rounds = 4000; // 비밀번호를 열쇠로 바꿀 때 되풀이하는 수 (일부러 느리게)

List<int> _key(String pw, List<int> salt) {
  var k = sha256.convert([...salt, ...utf8.encode(pw)]).bytes;
  for (var i = 0; i < _rounds; i++) {
    k = sha256.convert([...k, ...salt]).bytes;
  }
  return k;
}

Uint8List _xor(List<int> data, List<int> key, List<int> salt) {
  final out = Uint8List(data.length);
  final ctr = Uint8List(4);
  for (var i = 0, b = 0; i < data.length; b++) {
    ctr[0] = b >> 24 & 255;
    ctr[1] = b >> 16 & 255;
    ctr[2] = b >> 8 & 255;
    ctr[3] = b & 255;
    final block = sha256.convert([...key, ...salt, ...ctr]).bytes;
    for (var j = 0; j < 32 && i < data.length; j++, i++) {
      out[i] = data[i] ^ block[j];
    }
  }
  return out;
}

String _check(List<int> key) => base64Encode(Hmac(sha256, key).convert(utf8.encode('moabiz-backup-check')).bytes);

/// 백업 파일 내용 만들기. [password] 가 있으면 잠근다
Future<Uint8List> makeBackup({String? password}) async {
  final j = Map<String, dynamic>.from(store.dump());
  final atts = <String, String>{};
  for (final id in store.allAtts()) {
    final b = await getAtt(id);
    if (b != null) atts[id] = base64Encode(b);
    // 필기는 다시 열어 고칠 자료(획)도 같이
    if (id.startsWith('d')) {
      final v = await loadBlob('${id}v');
      if (v != null) atts['${id}v'] = base64Encode(v);
    }
  }
  j['atts'] = atts;
  final at = DateTime.now().millisecondsSinceEpoch;
  if (password == null || password.isEmpty) return Uint8List.fromList(utf8.encode(jsonEncode(j)));
  final rnd = Random.secure();
  final salt = [for (var i = 0; i < 16; i++) rnd.nextInt(256)];
  final key = _key(password, salt);
  final data = _xor(utf8.encode(jsonEncode(j)), key, salt);
  return Uint8List.fromList(utf8.encode(jsonEncode({
    'app': 'daykok',
    'v': 2,
    'enc': 1,
    'at': at,
    'n': store.itemCount,
    'salt': base64Encode(salt),
    'chk': _check(key),
    'data': base64Encode(data),
  })));
}

/// 고른 파일 한 개
class BackupFile {
  final Map<String, dynamic> head;
  BackupFile(this.head);
  bool get locked => head['enc'] == 1;
  DateTime? get at {
    final v = head['at'];
    return v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;
  }

  /// 안을 연다. 잠긴 파일인데 비밀번호가 틀리면 null
  Map<String, dynamic>? open([String? password]) {
    if (!locked) return head;
    try {
      final salt = base64Decode('${head['salt']}');
      final key = _key(password ?? '', salt);
      if (_check(key) != head['chk']) return null;
      final plain = _xor(base64Decode('${head['data']}'), key, salt);
      final j = Map<String, dynamic>.from(jsonDecode(utf8.decode(plain)) as Map);
      return j['app'] == 'daykok' ? j : null;
    } catch (_) {
      return null;
    }
  }
}

/// 파일을 읽어 아임노트 백업인지 본다. 아니면 null
BackupFile? readBackup(Uint8List bytes) {
  try {
    final j = Map<String, dynamic>.from(jsonDecode(utf8.decode(bytes, allowMalformed: true).trim()) as Map);
    if (j['app'] != 'daykok') return null;
    return BackupFile(j);
  } catch (_) {
    return null;
  }
}

/// 열린 백업 안에 든 것 세기 (미리 보기용)
Map<String, int> countOf(Map<String, dynamic> j) {
  int n(String k) => (j[k] is List) ? (j[k] as List).length : 0;
  var keeps = 0;
  for (final s in (j['shelves'] as List? ?? const [])) {
    if (s is Map && s['items'] is List) keeps += (s['items'] as List).length;
  }
  return {'메모': n('memos'), '할 일': n('todos'), '일정': n('plans'), '보관': keeps, '북마크': n('links'), '입출금': n('moneys'), '일기': n('diaries'), '기념일': n('annivs'), '나의 관리': n('cares'), '레시피': n('recipes')};
}

/// 백업으로 되살리기. 바꾸기 직전 지금 자료를 이 기기에 한 벌 남긴다
Future<bool> applyBackup(Map<String, dynamic> j) async {
  store.keepSafety();
  final atts = j['atts'];
  if (atts is Map) {
    for (final e in atts.entries) {
      try {
        await setAtt('${e.key}', base64Decode('${e.value}'));
      } catch (_) {}
    }
  }
  final copy = Map<String, dynamic>.from(j)..remove('atts');
  return store.restore(jsonEncode(copy));
}

/// 매주 자동 파일 백업 (대표님 12-05): 마지막 자동 파일이 7일 지났으면, 사진까지 든 백업 파일을
/// 휴대폰 「다운로드/ImNote」에 「아임노트자동백업_날짜.json」으로 저장하고 최근 4개만 남긴다. 앱에서만 (크롬 미리보기 X)
const kAutoPrefix = '아임노트자동백업_';
Future<void> autoFileBackup() async {
  try {
    if (!hasAppFolder || !store.autoFile || store.itemCount < 3) return;
    if (DateTime.now().millisecondsSinceEpoch - store.autoFileAt < const Duration(days: 7).inMilliseconds) return;
    final bytes = await makeBackup();
    final now = DateTime.now();
    final uri = await saveToAppFolder('$kAutoPrefix${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json', bytes);
    if (uri == null) return;
    store.markAutoFile();
    final autos = [for (final f in await listAppFolder()) if (f.name.startsWith(kAutoPrefix)) f]..sort((a, b) => b.at.compareTo(a.at));
    for (final f in autos.skip(4)) {
      await deleteAppFile(f.uri);
    }
  } catch (_) {}
}
