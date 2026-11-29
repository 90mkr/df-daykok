import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Directory? _d;

Future<Directory> _dir() async {
  final have = _d;
  if (have != null) return have;
  final base = await getApplicationDocumentsDirectory();
  final d = Directory('${base.path}/att');
  if (!await d.exists()) await d.create(recursive: true);
  _d = d;
  return d;
}

Future<bool> saveBlob(String id, Uint8List bytes) async {
  try {
    await File('${(await _dir()).path}/$id').writeAsBytes(bytes, flush: true);
    return true;
  } catch (_) {
    return false;
  }
}

Future<Uint8List?> loadBlob(String id) async {
  try {
    final f = File('${(await _dir()).path}/$id');
    if (!await f.exists()) return null;
    return await f.readAsBytes();
  } catch (_) {
    return null;
  }
}

Future<void> deleteBlob(String id) async {
  try {
    final f = File('${(await _dir()).path}/$id');
    if (await f.exists()) await f.delete();
  } catch (_) {}
}
