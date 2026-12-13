// 웹(크롬 미리보기) 사진 보관 — 브라우저 IndexedDB 에 (대표님 12-14: 사진 저장이 안 됨)
// 예전에는 localStorage(전체 5MB 남짓)에 넣어 사진 몇 장이면 가득 차 저장이 안 됐음.
// 예전에 localStorage 에 넣어 둔 사진은 그대로 읽어 줌.
import 'dart:convert';
import 'dart:typed_data';

import 'package:idb_shim/idb_browser.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _store = 'b';
Database? _db;

Future<Database> _open() async => _db ??= await idbFactoryBrowser.open('dk_att', version: 1, onUpgradeNeeded: (e) {
      if (!e.database.objectStoreNames.contains(_store)) e.database.createObjectStore(_store);
    });

Future<bool> saveBlob(String id, Uint8List bytes) async {
  try {
    final db = await _open();
    final tx = db.transaction(_store, idbModeReadWrite);
    await tx.objectStore(_store).put(bytes, id);
    await tx.completed;
    return true;
  } catch (_) {
    return false;
  }
}

Future<Uint8List?> loadBlob(String id) async {
  try {
    final db = await _open();
    final tx = db.transaction(_store, idbModeReadOnly);
    final v = await tx.objectStore(_store).getObject(id);
    await tx.completed;
    if (v is Uint8List) return v;
    if (v is List) return Uint8List.fromList(v.cast<int>());
  } catch (_) {}
  try {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString('dk_att_$id');
    return s == null ? null : base64Decode(s);
  } catch (_) {
    return null;
  }
}

Future<void> deleteBlob(String id) async {
  try {
    final db = await _open();
    final tx = db.transaction(_store, idbModeReadWrite);
    await tx.objectStore(_store).delete(id);
    await tx.completed;
  } catch (_) {}
  try {
    final sp = await SharedPreferences.getInstance();
    await sp.remove('dk_att_$id');
  } catch (_) {}
}
