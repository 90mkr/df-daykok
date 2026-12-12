import 'dart:math' as math;
// 메모 — 데이콕의 첫 화면. 떠오르는 대로 탁 적고, 분류는 나중에.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/att.dart';
import '../core/deco.dart';
import '../core/speak.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'split.dart';
import 'draw.dart';
import 'note.dart';

/// 사진 한 장 고르기 (찍기 / 앨범). 설정의 「사진 저장 크기」대로 긴 변을 줄여 받는다 (원본이면 그대로, 작은 사진은 늘리지 않음).
Future<Uint8List?> pickPhoto(BuildContext context) async {
  final src = await showDialog<ImageSource>(
    context: context,
    builder: (c) => SimpleDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(tr('사진 붙이기'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(c, ImageSource.camera), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('지금 찍기'), style: TextStyle(fontSize: 15, color: kInk))),
        SimpleDialogOption(onPressed: () => Navigator.pop(c, ImageSource.gallery), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('앨범에서 고르기'), style: TextStyle(fontSize: 15, color: kInk))),
      ],
    ),
  );
  if (src == null) return null;
  try {
    final max = store.photoMax?.toDouble();
    final x = await ImagePicker().pickImage(source: src, maxWidth: max, maxHeight: max, imageQuality: max == null ? null : 85);
    if (x == null) return null;
    return await x.readAsBytes();
  } catch (_) {
    if (context.mounted) toast(context, tr('사진을 가져오지 못했어요'));
    return null;
  }
}

/// 사진으로 새 메모 → 바로 열어 글을 덧붙일 수 있게
Future<void> newPhotoMemo(BuildContext context) async {
  final b = await pickPhoto(context);
  if (b == null) return;
  final id = await putAtt(b, 'p');
  if (!context.mounted) return;
  if (id == null) {
    toast(context, tr('사진을 저장하지 못했어요'));
    return;
  }
  final m = store.addMemo('', [id]);
  openNote(context, m);
}

/// 필기로 새 메모
Future<void> newDrawMemo(BuildContext context) async {
  final id = await newDrawAtt(context);
  if (!context.mounted || id == null) return;
  store.addMemo('', [id]);
  toast(context, tr('필기를 메모에 넣었어요'));
}

class MemoPage extends StatelessWidget {
  const MemoPage({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final pins = store.memos.where((m) => m.pin).toList()..sort((a, b) => b.at.compareTo(a.at));
          final rest = store.memos.where((m) => !m.pin).toList()..sort((a, b) => b.at.compareTo(a.at));

          // 쪽지 모양: 휴대폰에서도 두 줄(대표님 12-13), 넓은 화면은 세 줄 — 길이가 다른 쪽지가 빈틈없이 쌓이게 줄마다 따로 쌓음
          // 줄 모양: 예전처럼 날짜별 한 줄씩
          final grid = store.memoGrid;
          final cols = MediaQuery.sizeOf(ctx).width >= 700 ? 3 : 2;
          final rows = <Widget>[];
          double guess(Memo m) {
            // 쪽지 높이 짐작 (어느 줄이 짧은지 고르는 데만 씀)
            var h = 60.0;
            if (m.atts.isNotEmpty) h += 120;
            if (m.name.trim().isNotEmpty) h += 24;
            final t = m.text.trim();
            if (t.isNotEmpty) h += 20.0 * math.min(8, t.split('\n').fold<int>(0, (a, l) => a + 1 + l.length ~/ 12));
            return h;
          }

          void stack(List<Memo> list) {
            final colsKids = List.generate(cols, (_) => <Widget>[]);
            final heights = List.filled(cols, 0.0);
            for (final m in list) {
              var k = 0;
              for (var j = 1; j < cols; j++) {
                if (heights[j] < heights[k] - 1) k = j;
              }
              colsKids[k].add(Padding(padding: const EdgeInsets.only(bottom: 12), child: _Note(m, showDay: true)));
              heights[k] += guess(m) + 12;
            }
            rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var j = 0; j < cols; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(child: Column(children: colsKids[j])),
              ],
            ]));
          }

          if (grid) {
            if (pins.isNotEmpty) {
              rows.add(_Group(tr('고정'), ''));
              stack(pins);
            }
            if (rest.isNotEmpty) {
              if (pins.isNotEmpty) rows.add(_Group(tr('메모'), ''));
              if (pins.isEmpty) rows.add(const SizedBox(height: 14));
              stack(rest);
            }
          } else {
            if (pins.isNotEmpty) {
              rows.add(_Group(tr('고정'), ''));
              for (final m in pins) {
                rows.add(_MemoRow(m, showDay: true));
              }
            }
            final days = <String, List<Memo>>{};
            for (final m in rest) {
              days.putIfAbsent(ymd(m.time), () => []).add(m);
            }
            for (final list in days.values) {
              final t = list.first.time;
              final near = dayOnly(t).difference(dayOnly(now)).inDays.abs() <= 1;
              rows.add(_Group(dayLabel(t, now), near ? '${t.month}.${t.day} ${wk(t)}' : wkLong(t)));
              for (final m in list) {
                rows.add(_MemoRow(m));
              }
            }
          }

          // 노트 쓰기 단추가 늘 떠 있음 (대표님 12-12: 노트 쓰기가 중심 기능 — 작은 「필기로」 단추만으로는 못 찾음)
          return Stack(children: [
            Positioned.fill(child: ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 26, kPadR, 96),
            children: [
              // 오늘 날짜: 큰 숫자 + 작은 글 (크기 차이를 크게)
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${now.day}', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 62, fontWeight: FontWeight.w700, height: 0.95, letterSpacing: -3, color: headInk(context))),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${now.year}. ${now.month}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w300, color: headSub(context), height: 1.2)),
                    const SizedBox(height: 2),
                    Text(wkLong(now), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: headInk(context), height: 1.2, letterSpacing: -0.4)),
                  ]),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: tr('메모 '), style: TextStyle(fontWeight: FontWeight.w300, color: headSub(context))),
                    TextSpan(text: '${store.memos.length}', style: TextStyle(fontWeight: FontWeight.w700, color: headInk(context))),
                  ]), style: const TextStyle(fontSize: 12.5)),
                ),
              ]),
              const SizedBox(height: 22),
              QuickInput(hint: tr('떠오른 것 적기'), multi: true, onSubmit: (t) => store.addMemo(t)),
              // 글 말고: 손으로 쓰기 · 사진으로 남기기
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  _Mini(Icons.photo_camera_outlined, tr('사진으로'), () => newPhotoMemo(context)),
                  const SizedBox(width: 4),
                  // 보기 모양: 쪽지 ↔ 줄 (좁은 화면에서는 글자를 줄여 한 줄에 맞춘다)
                  Expanded(child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: GestureDetector(
                    onTap: () => store.setMemoGrid(!store.memoGrid),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 2, 6),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(store.memoGrid ? Icons.view_agenda_outlined : Icons.grid_view_rounded, size: 15, color: kSub),
                        const SizedBox(width: 4),
                        Text(store.memoGrid ? tr('줄로 보기') : tr('쪽지로 보기'), style: TextStyle(fontSize: 12, color: kSub, letterSpacing: -0.2)),
                      ]),
                    ),
                  )))),
                ]),
              ),
              const SizedBox(height: 2),
              if (rows.isEmpty) Empty(tr('아직 적은 것이 없어요.\n위 칸에 한 줄 적어 보세요.')),
              ...rows,
            ],
          )),
            Positioned(
              right: kPadR,
              bottom: 18,
              child: GestureDetector(
                onTap: () => openNote(context, store.addMemo('')),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.fromLTRB(16, 0, 20, 0),
                  decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(23), boxShadow: [BoxShadow(color: gSkin.shadow.withValues(alpha: 0.18), blurRadius: 16)]),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.edit_note_rounded, size: 22, color: kOnInk),
                    const SizedBox(width: 7),
                    Text(tr('노트 쓰기'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: kOnInk, letterSpacing: -0.3)),
                  ]),
                ),
              ),
            ),
          ]);
        },
      );
}

class _Mini extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Mini(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLineDark, width: 1)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: kInk),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.2)),
          ]),
        ),
      );
}

class _Group extends StatelessWidget {
  final String label;
  final String thin;
  const _Group(this.label, this.thin);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 6),
        child: Row(children: [
          SecLabel(label),
          const SizedBox(width: 7),
          Text(thin, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute)),
          const SizedBox(width: 10),
          Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
        ]),
      );
}

// 붙임쪽지 색 — 연한 아이보리 (모든 테마에서 같은 색)
const _notePaper = Color(0xFFFFF8DE);
const _noteLine = Color(0xFFEADFB4); // 테두리
const _noteFold = Color(0xFFEBDDA6); // 접힌 귀
const _noteTape = Color(0x33B79B4A); // 테이프 (비치는 누런 빛)
const _noteInk = Color(0xFF2A2924); // 글자
const _noteSub = Color(0xFF93895F); // 시각 · X

/// 붙임쪽지 한 장 (대표님 11-30: 메모는 종이를 붙여 둔 느낌으로 — 다른 화면과 구분되게).
/// 색은 아주 옅은 회색 한 가지(테마 글자색을 종이색에 살짝 섞은 것)라 어느 테마에서나 같이 쓴다.
class _Note extends StatelessWidget {
  final Memo m;
  final bool showDay;
  const _Note(this.m, {this.showDay = false});

  Future<void> _remove(BuildContext context) async {
    // 한 번에 지워지지 않게 꼭 묻는다
    if (!await confirm(context, tr('이 메모를 지울까요?'))) return;
    for (final a in m.atts) {
      dropAtt(a);
    }
    store.removeMemo(m);
  }

  @override
  Widget build(BuildContext context) {
    // 종이색: 연한 아이보리 한 가지 — 테마와 상관없이 늘 같은 색 (대표님 11-30: 회색은 칙칙함, 붙임쪽지는 원래 노란 기)
    // 어두운 테마에서도 종이가 밝으므로 글자색도 테마를 따르지 않고 여기서 정한다
    const paper = _notePaper;
    final hasAtt = m.atts.isNotEmpty;
    final text = m.text.trim();
    final name = m.name.trim();
    return GestureDetector(
      onTap: () => openNote(context, m),
      behavior: HitTestBehavior.opaque,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: double.infinity,
          // 높이는 글 길이를 따라 늘어난다 (아주 긴 글만 열두 줄에서 줄임)
          constraints: BoxConstraints(minHeight: 58 * fz(context)),
          decoration: BoxDecoration(
            color: paper,
            // 12-02 대표님: 메모지 개선 — 위는 밝고 아래로 살짝 따뜻하게 (종이 결 느낌)
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFFBEA), Color(0xFFFFF4D2)]),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: _noteLine, width: 1),
            boxShadow: [BoxShadow(color: gSkin.shadow.withValues(alpha: 0.13), blurRadius: 12, offset: Offset.zero)],
          ),
          child: CustomPaint(
            painter: _Fold(_noteFold, kPaper),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 22, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (hasAtt) ...[
                  ClipRRect(borderRadius: BorderRadius.circular(3), child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 120), child: SizedBox(width: double.infinity, child: AttImage(m.atts.first)))),
                  const SizedBox(height: 8),
                ],
                if (name.isNotEmpty) ...[
                  Text(ka(name), maxLines: 2, overflow: TextOverflow.ellipsis, style: decoStyle(const TextStyle(fontSize: 15.5, height: 1.35, fontWeight: FontWeight.w700, color: _noteInk, letterSpacing: -0.4), m.font, m.ink)),
                  if (text.isNotEmpty) const SizedBox(height: 4),
                ],
                if (text.isNotEmpty)
                  Text(ka(text), maxLines: 8, overflow: TextOverflow.ellipsis, style: decoStyle(const TextStyle(fontSize: 13.5, height: 1.42, fontWeight: FontWeight.w500, color: _noteInk, letterSpacing: -0.3), m.font, m.ink))
                else if (!hasAtt && name.isEmpty)
                  Text(m.title, style: const TextStyle(fontSize: 13, color: _noteSub)),
                const SizedBox(height: 7),
                Row(children: [
                  Text(showDay ? (ymd(m.time) == ymd(DateTime.now()) ? hm(m.time) : '${m.time.month}.${m.time.day}') : hm(m.time), style: const TextStyle(fontSize: 10.5, color: _noteSub, letterSpacing: -0.2)),
                  if (m.atts.length > 1) Text('   +${m.atts.length - 1}', style: const TextStyle(fontSize: 10.5, color: _noteSub)),
                ]),
              ]),
            ),
          ),
        ),
        // 위쪽: 붙인 테이프 (고정한 메모는 핀)
        Positioned(
          top: m.pin && gSkin.art3d ? -14 : -7,
          left: 0,
          right: 0,
          child: Center(
            child: m.pin
                ? (gSkin.art3d ? Image.asset(gSkin.artSet.isEmpty ? 'assets/art/a_pin.png' : 'assets/art/a_${gSkin.artSet}_pin.png', width: 30, height: 30, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => Icon(Icons.push_pin_rounded, size: 15, color: kBlue)) : Icon(Icons.push_pin_rounded, size: 15, color: kBlue))
                // 12-02: 반투명 종이테이프 — 살짝 비스듬히, 양 끝은 찢긴 듯 들쭉날쭉
                : Transform.rotate(angle: (m.at % 7 - 3) * 0.012, child: CustomPaint(size: const Size(58, 16), painter: _Tape(!gSkin.art3d ? _noteTape : gSkin.artSet.isEmpty ? const Color(0x55A9B8F0) : gSkin.tabOn.withValues(alpha: 0.28)))),
          ),
        ),
        // 지우기 (작게 · 누르면 한 번 묻는다)
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            onTap: () => _remove(context),
            behavior: HitTestBehavior.opaque,
            child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 9, 12), child: Icon(Icons.close_rounded, size: 14, color: _noteSub.withValues(alpha: 0.7))),
          ),
        ),
      ]),
    );
  }
}

/// 쪽지 오른쪽 아래 접힌 귀
/// 홈에서도 같은 붙임쪽지를 쓴다 (고정 메모 — 대표님 11-30)
class MemoNote extends StatelessWidget {
  final Memo m;
  const MemoNote(this.m, {super.key});
  @override
  Widget build(BuildContext context) => _Note(m, showDay: true);
}

/// 종이테이프: 반투명 띠, 양 끝을 톱니처럼 들쭉날쭉하게 (찢어 붙인 느낌)
class _Tape extends CustomPainter {
  final Color color;
  const _Tape(this.color);
  @override
  void paint(Canvas c, Size s) {
    final p = Path()..moveTo(0, 0);
    p.lineTo(s.width, 0);
    for (var i = 1; i <= 4; i++) {
      p.lineTo(s.width - (i.isOdd ? 2.5 : 0), s.height * i / 4);
    }
    p.lineTo(0, s.height);
    for (var i = 3; i >= 0; i--) {
      p.lineTo(i.isOdd ? 2.5 : 0, s.height * i / 4);
    }
    p.close();
    c.drawPath(p, Paint()..color = color);
    // 테이프 결: 위쪽에 아주 옅은 밝은 줄
    c.drawRect(Rect.fromLTWH(3, 2, s.width - 6, 1.2), Paint()..color = const Color(0x33FFFFFF));
  }

  @override
  bool shouldRepaint(covariant _Tape o) => o.color != color;
}

class _Fold extends CustomPainter {
  final Color fold;
  final Color back;
  const _Fold(this.fold, this.back);
  @override
  void paint(Canvas canvas, Size size) {
    const k = 13.0;
    final w = size.width, h = size.height;
    // 귀가 접혀 드러난 바깥(종이 뒤 바탕색)
    canvas.drawPath(Path()..moveTo(w - k, h)..lineTo(w, h - k)..lineTo(w, h)..close(), Paint()..color = back);
    // 접힌 면
    canvas.drawPath(Path()..moveTo(w - k, h)..lineTo(w - k, h - k)..lineTo(w, h - k)..close(), Paint()..color = fold);
  }

  @override
  bool shouldRepaint(_Fold old) => old.fold != fold || old.back != back;
}

class _MemoRow extends StatelessWidget {
  final Memo m;
  final bool showDay;
  const _MemoRow(this.m, {this.showDay = false});
  @override
  Widget build(BuildContext context) {
    final head = m.name.isNotEmpty ? m.name : firstLine(m.text);
    final body = m.name.isNotEmpty ? m.text.trim() : restLines(m.text);
    return InkWell(
      onTap: () => openNote(context, m),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 38 * fz(context),
            child: Padding(
              padding: const EdgeInsets.only(top: 2.5),
              child: Text(showDay ? (ymd(m.time) == ymd(DateTime.now()) ? hm(m.time) : '${m.time.month}.${m.time.day}') : hm(m.time), style: TextStyle(fontSize: 11.5, color: kMute, fontWeight: FontWeight.w400, letterSpacing: -0.2)),
            ),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (head.isNotEmpty) Text(ka(head), maxLines: 2, overflow: TextOverflow.ellipsis, style: decoStyle(TextStyle(fontSize: 15, height: 1.4, color: kInk, fontWeight: FontWeight.w500, letterSpacing: -0.3), m.font, m.ink)),
              if (body.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(ka(body), maxLines: 3, overflow: TextOverflow.ellipsis, style: decoStyle(TextStyle(fontSize: 13, height: 1.4, color: kSub, letterSpacing: -0.2), m.font, 0)),
                ),
              if (m.atts.isNotEmpty) Padding(padding: EdgeInsets.only(top: head.isEmpty ? 1 : 7), child: AttStrip(m.atts)),
            ]),
          ),
          if (m.pin) Padding(padding: EdgeInsets.only(left: 8, top: 2), child: Icon(Icons.push_pin_outlined, size: 14, color: kBlue)),
        ]),
      ),
    );
  }
}

/// 메모 한 개: 고치기 · 사진·필기 붙이기 · 고정 · 다른 곳으로 보내기 · 지우기
class MemoSheet extends StatefulWidget {
  final Memo m;
  final bool actionsOnly; // 노트 화면의 「더 보기」: 글 칸 없이 보내기·고정·지우기만
  const MemoSheet(this.m, {super.key, this.actionsOnly = false});
  @override
  State<MemoSheet> createState() => _MemoSheetState();
}

class _MemoSheetState extends State<MemoSheet> {
  late final _c = TextEditingController(text: widget.m.text);
  late bool _deco = widget.m.font.isNotEmpty || widget.m.ink != 0; // 꾸미기 줄 펼침

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Memo get m => widget.m;
  String get _text => _c.text.trim();

  void _wipe() {
    for (final a in m.atts) {
      dropAtt(a);
    }
    store.removeMemo(m);
  }

  void _save() {
    if (_text.isEmpty && m.atts.isEmpty) {
      store.removeMemo(m);
    } else {
      m.text = _text;
      store.changed();
    }
    Navigator.pop(context);
  }

  /// 필기는 다시 열어 이어 쓰고, 사진은 크게 보기
  Future<void> _openAtt(String a) async {
    if (!a.startsWith('d')) return viewAtt(context, a);
    final n = await editDrawAtt(context, a);
    if (n == null || !mounted) return;
    setState(() {
      final i = m.atts.indexOf(a);
      if (i >= 0) m.atts[i] = n;
    });
    m.text = _text;
    store.changed();
  }

  Future<void> _add(bool draw) async {
    if (m.atts.length >= kMaxAtts) {
      toast(context, tr('메모 하나에 {0}장까지 붙일 수 있어요', [kMaxAtts]));
      return;
    }
    String? id;
    if (draw) {
      id = await newDrawAtt(context);
      if (id == null) return;
    } else {
      final b = await pickPhoto(context);
      if (b == null) return;
      id = await putAtt(b, 'p');
    }
    if (!mounted) return;
    if (id == null) {
      toast(context, tr('저장하지 못했어요'));
      return;
    }
    final nid = id;
    setState(() => m.atts.add(nid));
    m.text = _text;
    store.changed();
  }

  /// 다른 곳으로 보낼 때: 사진·필기는 따라가지 않는다는 것을 먼저 알림
  Future<bool> _okToSend() async {
    if (_text.isEmpty) {
      toast(context, tr('보낼 글이 없어요. 글을 먼저 적어 주세요'));
      return false;
    }
    if (m.atts.isEmpty) return true;
    return confirm(context, tr('붙인 사진·필기는 함께 가지 않고 지워져요.\n글만 보낼까요?'), yes: tr('글만 보내기'));
  }

  Future<void> _toTodo() async {
    if (!await _okToSend() || !mounted) return;
    final t = firstLine(_text);
    _wipe();
    store.addTodo(t);
    Navigator.pop(context);
    toast(context, tr('할 일로 보냈어요'));
  }

  Future<void> _toPlan() async {
    if (!await _okToSend() || !mounted) return;
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: now, firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 5), helpText: tr('언제 일정인가요?'));
    if (d == null || !mounted) return;
    final t = firstLine(_text);
    _wipe();
    store.addPlan(t, ymd(d));
    Navigator.pop(context);
    toast(context, tr('{0}월 {1}일 일정으로 보냈어요', [d.month, d.day]));
  }

  Future<void> _toKeep() async {
    if (!await _okToSend() || !mounted) return;
    if (store.shelves.isEmpty) store.addShelf(tr('자주 꺼내 보는 것'));
    final s = await showDialog<Shelf>(
      context: context,
      builder: (c) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(tr('어느 분류에 보관할까요?'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        children: [
          for (final s in store.shelves)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, s),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
              child: Text(s.name, style: TextStyle(fontSize: 15, color: kInk)),
            ),
        ],
      ),
    );
    if (s == null || !mounted) return;
    final head = firstLine(_text);
    final body = restLines(_text);
    _wipe();
    store.addKeep(s, head, body);
    Navigator.pop(context);
    toast(context, tr('「{0}」에 보관했어요', [s.name]));
  }

  Future<void> _delete() async {
    if (!await confirm(context, tr('이 메모를 지울까요?'))) return;
    if (!mounted) return;
    _wipe();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => widget.actionsOnly ? _actions() : SheetBody(
        title: tr('메모'),
        thin: '${dayLabel(m.time, DateTime.now())} ${hm(m.time)}',
        children: [
          Field(controller: _c, minLines: m.atts.isEmpty ? 4 : 2, maxLines: 10, hint: tr('내용'), look: (t) => decoStyle(t, m.font, m.ink)),
          if (_deco) ...[
            const SizedBox(height: 10),
            DecoBar(font: m.font, ink: m.ink, onChange: (f, i) {
              setState(() {
                m.font = f;
                m.ink = i;
              });
              if (store.memos.contains(m)) store.changed();
            }),
          ],
          if (m.atts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in m.atts)
                Stack(clipBehavior: Clip.none, children: [
                  GestureDetector(
                    onTap: () => _openAtt(a),
                    child: Container(
                      width: 84,
                      height: 84,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), border: Border.all(color: kLineDark, width: 1)),
                      child: AttImage(a),
                    ),
                  ),
                  Positioned(
                    top: -6,
                    right: -6,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => m.atts.remove(a));
                        dropAtt(a);
                        store.changed();
                      },
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(color: kInk, shape: BoxShape.circle, border: Border.all(color: kOnInk, width: 1)),
                        child: Icon(Icons.close_rounded, size: 13, color: kOnInk),
                      ),
                    ),
                  ),
                ]),
            ]),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Act(Icons.text_fields_rounded, tr('글꼴·색'), on: _deco, onTap: () => setState(() => _deco = !_deco)),
            Act(Icons.gesture_rounded, tr('필기'), onTap: () => _add(true)),
            Act(Icons.photo_camera_outlined, tr('사진'), onTap: () => _add(false)),
            Act(m.pin ? Icons.push_pin : Icons.push_pin_outlined, m.pin ? tr('고정됨') : tr('고정'), on: m.pin, onTap: () {
              setState(() => m.pin = !m.pin);
              store.changed();
            }),
            Act(Icons.check_box_outlined, tr('할 일로'), onTap: _toTodo),
            Act(Icons.calendar_today_outlined, tr('일정으로'), onTap: _toPlan),
            // 여러 날 일정이 적힌 메모면 날짜별로 나눠 넣는다 (메모는 그대로 둔다)
            if (store.uses('cal') && splitPlans(_text, DateTime.now()).length >= 2) Act(Icons.call_split_rounded, tr('일정으로 나누기'), on: true, onTap: () => openSheet(context, SplitSheet(text: _text))),
            Act(Icons.folder_outlined, tr('보관함으로'), onTap: _toKeep),
            if (_text.isNotEmpty) Act(Icons.copy_rounded, tr('복사'), onTap: () => copyText(context, _text)),
            // 듣기: 음성 안내를 켠 사람만. 잠근 메모는 읽지 않는다
            if (store.voice && _text.isNotEmpty && !store.lockedCfg('memo')) Act(Icons.volume_up_outlined, tr('듣기'), onTap: () => Speak.say(_text)),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            InkBtn(tr('지우기'), line: true, color: kRed, onTap: _delete),
            const SizedBox(width: 10),
            Expanded(child: InkBtn(tr('저장'), onTap: _save)),
          ]),
        ],
      );

  Widget _actions() => SheetBody(
        title: m.name.isNotEmpty ? m.name : tr('노트'),
        thin: '${dayLabel(m.time, DateTime.now())} ${hm(m.time)}',
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            Act(m.pin ? Icons.push_pin : Icons.push_pin_outlined, m.pin ? tr('고정됨') : tr('고정'), on: m.pin, onTap: () {
              setState(() => m.pin = !m.pin);
              store.changed();
            }),
            Act(Icons.check_box_outlined, tr('할 일로'), onTap: _toTodo),
            Act(Icons.calendar_today_outlined, tr('일정으로'), onTap: _toPlan),
            if (store.uses('cal') && splitPlans(_text, DateTime.now()).length >= 2) Act(Icons.call_split_rounded, tr('일정으로 나누기'), on: true, onTap: () => openSheet(context, SplitSheet(text: _text))),
            Act(Icons.folder_outlined, tr('보관함으로'), onTap: _toKeep),
            if (_text.isNotEmpty) Act(Icons.copy_rounded, tr('복사'), onTap: () => copyText(context, _text)),
            if (store.voice && _text.isNotEmpty && !store.lockedCfg('memo')) Act(Icons.volume_up_outlined, tr('듣기'), onTap: () => Speak.say(_text)),
          ]),
          const SizedBox(height: 18),
          InkBtn(tr('이 노트 지우기'), line: true, color: kRed, onTap: _delete),
        ],
      );
}
