import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

Future<bool> saveBlob(String id, Uint8List bytes) async {
  try {
    final sp = await SharedPreferences.getInstance();
    return await sp.setString('dk_att_$id', base64Encode(bytes));
  } catch (_) {
    return false;
  }
}

Future<Uint8List?> loadBlob(String id) async {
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
    final sp = await SharedPreferences.getInstance();
    await sp.remove('dk_att_$id');
  } catch (_) {}
}
