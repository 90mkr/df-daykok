// 살 것(옛 이름 장보기) — 살 것을 탁 적고, 담으면 누른다. 담은 것은 아래로 접히고, 예전에 샀던 것은 「자주 사는 것」에서 한 번에 다시 넣는다.
import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});
  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  bool _showDone = true;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final open = store.shops.where((t) => !t.done).toList()..sort((a, b) => b.at.compareTo(a.at));
          final done = store.shops.where((t) => t.done).toList()..sort((a, b) => b.at.compareTo(a.at));
          final often = store.shopOften();
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('살 것'), thin: open.isEmpty ? (done.isEmpty ? '' : tr('다 담았어요')) : tr('{0}개 남음', [open.length])),
              const SizedBox(height: 22),
              QuickInput(hint: tr('예: 우유 2개'), onSubmit: (t) => store.addShop(t)),
              // 자주 사는 것: 누르면 바로 목록에
              if (often.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 34,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    Center(child: Padding(padding: const EdgeInsets.only(right: 9), child: Text(tr('자주 사는 것'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kSub)))),
                    for (final n in often)
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: GestureDetector(
                          onTap: () => store.addShop(n),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(17), border: Border.all(color: kLineDark, width: 1)),
                            child: Text('+ $n', style: TextStyle(fontSize: 12.5, color: kInk, letterSpacing: -0.2)),
                          ),
                        ),
                      ),
                  ]),
                ),
              ],
              const SizedBox(height: 10),
              if (open.isEmpty && done.isEmpty) Empty(tr('살 것을 위 칸에 적어 두세요.\n가게에서 담을 때마다 누르면 됩니다.')),
              for (final t in open) _ShopRow(t),
              if (done.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(children: [
                  GestureDetector(
                    onTap: () => setState(() => _showDone = !_showDone),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(text: tr('담은 것 '), style: TextStyle(fontWeight: FontWeight.w300, color: kSub)),
                          TextSpan(text: '${done.length}', style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                        ]), style: const TextStyle(fontSize: 12.5)),
                        const SizedBox(width: 4),
                        Icon(_showDone ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 18, color: kSub),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
                  GestureDetector(
                    onTap: () async {
                      if (await confirm(context, tr('담은 것 {0}개를 목록에서 지울까요?', [done.length]))) store.clearShopDone();
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(padding: const EdgeInsets.only(left: 10, top: 6, bottom: 6), child: Text(tr('비우기'), style: TextStyle(fontSize: 11.5, color: kSub))),
                  ),
                ]),
                if (_showDone) for (final t in done) _ShopRow(t),
              ],
            ],
          );
        },
      );
}

class _ShopRow extends StatelessWidget {
  final Shop t;
  const _ShopRow(this.t);
  @override
  Widget build(BuildContext context) => GestureDetector(
        // 가게에서 한 손으로: 줄 어디를 눌러도 담김
        onTap: () => store.toggleShop(t),
        onLongPress: () => openSheet(context, _ShopSheet(t)),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 23,
              height: 23,
              margin: const EdgeInsets.only(right: 13),
              decoration: BoxDecoration(color: t.done ? kInk : kField, shape: BoxShape.circle, border: Border.all(color: t.done ? kInk : kMute, width: 1)),
              child: t.done ? Icon(Icons.check_rounded, size: 15, color: kOnInk) : null,
            ),
            Expanded(
              child: Text(ka(t.text),
                  style: TextStyle(fontSize: 16, height: 1.4, letterSpacing: -0.3, fontWeight: t.done ? FontWeight.w400 : FontWeight.w500, color: t.done ? kMute : kInk, decoration: t.done ? TextDecoration.lineThrough : null, decorationColor: kMute)),
            ),
            GestureDetector(
              onTap: () => openSheet(context, _ShopSheet(t)),
              behavior: HitTestBehavior.opaque,
              child: Padding(padding: const EdgeInsets.only(left: 10, top: 2), child: Icon(Icons.more_horiz_rounded, size: 19, color: kMute)),
            ),
          ]),
        ),
      );
}

class _ShopSheet extends StatefulWidget {
  final Shop t;
  const _ShopSheet(this.t);
  @override
  State<_ShopSheet> createState() => _ShopSheetState();
}

class _ShopSheetState extends State<_ShopSheet> {
  late final _c = TextEditingController(text: widget.t.text);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return SheetBody(title: tr('살 것'), thin: t.done ? tr('담은 것') : null, children: [
      Field(controller: _c, hint: tr('살 물건'), autofocus: true),
      const SizedBox(height: 18),
      Row(children: [
        InkBtn(tr('지우기'), line: true, color: kRed, onTap: () {
          store.removeShop(t);
          Navigator.pop(context);
        }),
        const SizedBox(width: 10),
        Expanded(
          child: InkBtn(tr('저장'), onTap: () {
            final v = _c.text.trim();
            if (v.isEmpty) {
              store.removeShop(t);
            } else {
              t.text = v;
              store.changed();
            }
            Navigator.pop(context);
          }),
        ),
      ]),
    ]);
  }
}


/// 「살 것 우유 2개」「장보기 우유」「shopping list milk」처럼 시작하면 뒤의 물건만 돌려준다 (아니면 null).
/// 말로 적을 때는 띄어쓰기가 제각각이라 「살것」「장 보기」도 받는다.
String? shopWords(String text) {
  final m = RegExp(r'^\s*(살\s*것|살\s*거|장\s*보기|shopping\s*list|to\s*buy)\s*[:,·]?\s+(.+)$', caseSensitive: false, dotAll: true).firstMatch(text);
  final rest = m?.group(2)?.trim() ?? '';
  return rest.isEmpty ? null : rest;
}
