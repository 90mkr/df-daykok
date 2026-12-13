// 메모에 붙는 사진·필기 — 저장 · 불러오기 · 보여 주기
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'blob.dart';
import 'l10n.dart';
import 'savepic.dart';
import 'theme.dart';

const kMaxAtts = 5; // 메모 한 개에 붙일 수 있는 장 수

final _mem = <String, Uint8List>{};
int _n = 0;

/// 저장하고 이름을 돌려준다 (실패하면 null). kind: p = 사진, d = 필기
Future<String?> putAtt(Uint8List bytes, String kind) async {
  final id = '$kind${DateTime.now().millisecondsSinceEpoch}_${_n++}';
  if (!await saveBlob(id, bytes)) return null;
  _mem[id] = bytes;
  return id;
}

/// 이름을 그대로 두고 저장 (내보낸 파일을 가져올 때)
Future<bool> setAtt(String id, Uint8List bytes) async {
  if (!await saveBlob(id, bytes)) return false;
  _mem[id] = bytes;
  return true;
}

Future<Uint8List?> getAtt(String id) async {
  final m = _mem[id];
  if (m != null) return m;
  final b = await loadBlob(id);
  if (b != null) _mem[id] = b;
  return b;
}

Future<void> dropAtt(String id) async {
  _mem.remove(id);
  await deleteBlob(id);
  if (id.startsWith('d')) await deleteBlob('${id}v'); // 필기를 다시 고칠 자료
}

/// 붙인 그림 한 장
class AttImage extends StatefulWidget {
  final String id;
  final BoxFit fit;
  const AttImage(this.id, {super.key, this.fit = BoxFit.cover});
  @override
  State<AttImage> createState() => _AttImageState();
}

class _AttImageState extends State<AttImage> {
  late Future<Uint8List?> _f = getAtt(widget.id);

  @override
  void didUpdateWidget(AttImage old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _f = getAtt(widget.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _f,
        initialData: _mem[widget.id],
        builder: (c, s) {
          final b = s.data;
          if (b == null) {
            return Container(color: kSoft, alignment: Alignment.center, child: Icon(s.connectionState == ConnectionState.done ? Icons.broken_image_outlined : Icons.image_outlined, size: 18, color: kMute));
          }
          // 필기는 선이 잘리지 않게 통째로, 사진은 칸을 채움
          final fit = (widget.fit == BoxFit.cover && widget.id.startsWith('d')) ? BoxFit.contain : widget.fit;
          final img = Image.memory(b, fit: fit, gaplessPlayback: true, errorBuilder: (_, __, ___) => Container(color: kSoft));
          // 검정 바탕에서 사진은 원래 색으로 (필기는 화면처럼 어둡게 둔다)
          return img;
        },
      );
}

/// 작은 그림 줄 (목록용)
class AttStrip extends StatelessWidget {
  final List<String> ids;
  final double size;
  const AttStrip(this.ids, {super.key, this.size = 58});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: 6, children: [
        for (final id in ids)
          Container(
            width: size,
            height: size,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1)),
            child: AttImage(id),
          ),
      ]);
}

/// 크게 보기 (두 손가락으로 늘리기)
void viewAtt(BuildContext context, String id) => showDialog<void>(
      context: context,
      barrierColor: const Color(0xE61B2437),
      builder: (c) => GestureDetector(
        onTap: () => Navigator.pop(c),
        child: SafeArea(
          child: Stack(children: [
            Positioned.fill(child: InteractiveViewer(maxScale: 5, child: Center(child: AttImage(id, fit: BoxFit.contain)))),
            Positioned(top: 8, right: 8, child: IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26))),
            // 대표님 12-14: 붙인 사진·그림을 사진첩에 저장
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () async {
                    final b = await getAtt(id);
                    if (b != null && c.mounted) await savePic(c, b, 'ImNote');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      Text(tr('사진첩에 저장'), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
