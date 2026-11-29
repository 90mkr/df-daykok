// 보관함 — 지우지 않고 계속 두고 꺼내 보는 것 (번호·코드·계정 등). 날짜 없이 분류별로 쌓는다.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class KeepPage extends StatefulWidget {
  const KeepPage({super.key});
  @override
  State<KeepPage> createState() => _KeepPageState();
}

class _KeepPageState extends State<KeepPage> {
  String? _id; // 보고 있는 분류

  Future<void> _addShelf() async {
    final name = await askText(context, tr('새 분류'), hint: tr('예: 사이트 키, 코드'));
    if (name == null || name.isEmpty) return;
    final s = store.addShelf(name);
    setState(() => _id = s.id);
  }

  Future<void> _editShelf(Shelf s) async {
    final r = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('「${s.name}」', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(c, 'name'), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('이름 바꾸기'), style: TextStyle(fontSize: 15, color: kInk))),
          SimpleDialogOption(onPressed: () => Navigator.pop(c, 'del'), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), child: Text(tr('분류 지우기'), style: TextStyle(fontSize: 15, color: kRed))),
        ],
      ),
    );
    if (!mounted || r == null) return;
    if (r == 'name') {
      final name = await askText(context, tr('분류 이름'), init: s.name);
      if (name == null || name.isEmpty) return;
      s.name = name;
      store.changed();
    } else {
      final msg = s.items.isEmpty ? tr('「{0}」 분류를 지울까요?', [s.name]) : tr('「{0}」 분류와 안에 든 {1}개를 모두 지울까요?', [s.name, s.items.length]);
      if (!await confirm(context, msg)) return;
      store.shelves.removeWhere((e) => e.id == s.id);
      store.changed();
      if (mounted) setState(() => _id = null);
    }
  }

  Shelf? _current(List<Shelf> shelves) {
    for (final s in shelves) {
      if (s.id == _id) return s;
    }
    return shelves.isEmpty ? null : shelves.first;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final shelves = store.shelves;
          final Shelf? cur = _current(shelves);
          final total = shelves.fold<int>(0, (a, s) => a + s.items.length);

          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('보관함'), thin: tr('{0}개', [total])),
              const SizedBox(height: 6),
              Text(tr('지우지 않고 두고, 필요할 때 꺼내 보는 것'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w300, color: kSub, letterSpacing: -0.2)),
              const SizedBox(height: 20),
              // 분류: 각진 탭을 이어 붙임 (고른 것만 짙게)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < shelves.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _id = shelves[i].id),
                      onLongPress: () => _editShelf(shelves[i]),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: shelves[i].id == cur?.id ? kInk : Colors.white,
                          border: Border(
                            top: BorderSide(color: shelves[i].id == cur?.id ? kInk : kLineDark, width: 1),
                            bottom: BorderSide(color: shelves[i].id == cur?.id ? kInk : kLineDark, width: 1),
                            right: BorderSide(color: shelves[i].id == cur?.id ? kInk : kLineDark, width: 1),
                            left: i == 0 ? BorderSide(color: shelves[i].id == cur?.id ? kInk : kLineDark, width: 1) : BorderSide.none,
                          ),
                        ),
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: shelves[i].name),
                          TextSpan(text: '  ${shelves[i].items.length}', style: TextStyle(fontWeight: FontWeight.w300, color: shelves[i].id == cur?.id ? Colors.white70 : kMute)),
                        ]), style: TextStyle(fontSize: 13, fontWeight: shelves[i].id == cur?.id ? FontWeight.w700 : FontWeight.w400, color: shelves[i].id == cur?.id ? Colors.white : kInk, letterSpacing: -0.3)),
                      ),
                    ),
                  GestureDetector(
                    onTap: _addShelf,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 38,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: const BorderSide(color: kLineDark, width: 1),
                          bottom: const BorderSide(color: kLineDark, width: 1),
                          right: const BorderSide(color: kLineDark, width: 1),
                          left: shelves.isEmpty ? const BorderSide(color: kLineDark, width: 1) : BorderSide.none,
                        ),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.add_rounded, size: 15, color: kSub),
                        SizedBox(width: 3),
                        Text(tr('분류'), style: TextStyle(fontSize: 13, color: kSub)),
                      ]),
                    ),
                  ),
                ]),
              ),
              if (cur == null)
                Empty(tr('분류를 먼저 만들어 주세요.'))
              else ...[
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () => openSheet(context, KeepSheet(shelf: cur)),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLineDark, width: 1)),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(children: [
                      const Icon(Icons.add_rounded, size: 18, color: kInk),
                      const SizedBox(width: 8),
                      Expanded(child: Text(tr('「{0}」에 추가', [cur.name]), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: kInk, letterSpacing: -0.3))),
                    ]),
                  ),
                ),
                const SizedBox(height: 6),
                if (cur.items.isEmpty) Empty(tr('아직 넣은 것이 없어요.\n분류 이름을 길게 누르면 이름을 바꾸거나 지울 수 있어요.')),
                for (final k in cur.items) _KeepRow(cur, k),
              ],
            ],
          );
        },
      );
}

class _KeepRow extends StatelessWidget {
  final Shelf shelf;
  final Keep k;
  const _KeepRow(this.shelf, this.k);
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: GestureDetector(
              onTap: () => openSheet(context, KeepSheet(shelf: shelf, k: k)),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(k.title.isEmpty ? tr('(제목 없음)') : k.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3, height: 1.3)),
                  if (k.body.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(ka(k.body), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.4, color: kSub, letterSpacing: -0.2)),
                    ),
                ]),
              ),
            ),
          ),
          // 내용 바로 복사 (번호·코드를 꺼내 쓰는 용도)
          GestureDetector(
            onTap: () => copyText(context, k.body.isEmpty ? k.title : k.body, tr('내용을 복사했어요')),
            behavior: HitTestBehavior.opaque,
            child: const Padding(padding: EdgeInsets.fromLTRB(14, 14, 2, 14), child: Icon(Icons.copy_rounded, size: 17, color: kSub)),
          ),
        ]),
      );
}

/// 보관 항목: 새로 넣기 · 고치기 · 지우기
class KeepSheet extends StatefulWidget {
  final Shelf shelf;
  final Keep? k;
  const KeepSheet({super.key, required this.shelf, this.k});
  @override
  State<KeepSheet> createState() => _KeepSheetState();
}

class _KeepSheetState extends State<KeepSheet> {
  late final _t = TextEditingController(text: widget.k?.title ?? '');
  late final _b = TextEditingController(text: widget.k?.body ?? '');

  @override
  void dispose() {
    _t.dispose();
    _b.dispose();
    super.dispose();
  }

  void _save() {
    final t = _t.text.trim();
    final b = _b.text.trim();
    final k = widget.k;
    if (t.isEmpty && b.isEmpty) {
      Navigator.pop(context);
      return;
    }
    if (k == null) {
      store.addKeep(widget.shelf, t, b);
    } else {
      k.title = t;
      k.body = b;
      store.changed();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.k;
    return SheetBody(title: widget.shelf.name, thin: k == null ? tr('새로 넣기') : null, children: [
      Field(controller: _t, hint: tr('제목 (예: 네이버 지도 키)'), bold: true, autofocus: k == null),
      const SizedBox(height: 8),
      Field(controller: _b, minLines: 4, maxLines: 10, hint: tr('내용')),
      const SizedBox(height: 18),
      Row(children: [
        if (k != null) ...[
          InkBtn(tr('지우기'), line: true, color: kRed, onTap: () async {
            if (!await confirm(context, tr('「{0}」을(를) 지울까요?', [k.title]))) return;
            widget.shelf.items.removeWhere((e) => e.id == k.id);
            store.changed();
            if (context.mounted) Navigator.pop(context);
          }),
          const SizedBox(width: 10),
        ],
        Expanded(child: InkBtn(tr('저장'), onTap: _save)),
      ]),
    ]);
  }
}
