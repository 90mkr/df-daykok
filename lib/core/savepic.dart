// 사진첩에 저장 (대표님 12-14: 「사진 저장이 안 된다」 — 전에는 공유 창만 열렸음)
// 앱: 휴대폰 사진첩의 「ImNote」 앨범에 바로 저장. 크롬 미리보기는 사진첩이 없어 공유 창(내려받기)으로.
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import 'l10n.dart';
import 'ui.dart';

Future<void> savePic(BuildContext context, Uint8List b, String name) async {
  final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), '').trim();
  if (kIsWeb) {
    await Share.shareXFiles([XFile.fromData(b, mimeType: 'image/png', name: '${safe.isEmpty ? 'ImNote' : safe}.png')]);
    return;
  }
  try {
    if (!await Gal.hasAccess(toAlbum: true)) {
      if (!await Gal.requestAccess(toAlbum: true)) {
        if (context.mounted) toast(context, tr('사진첩 저장을 허용해 주세요'));
        return;
      }
    }
    await Gal.putImageBytes(b, album: 'ImNote');
    if (context.mounted) toast(context, tr('사진첩에 저장했어요'));
  } catch (_) {
    if (context.mounted) toast(context, tr('저장하지 못했어요'));
  }
}
