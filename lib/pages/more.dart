// 더 보기 — 앱 안내 · 전체 내보내기/가져오기 (지금은 이 기기에만 저장되므로 옮길 길을 둔다)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/feature.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

void openMore(BuildContext context) => openSheet(context, const _More());

class _More extends StatefulWidget {
  const _More();
  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {

  Future<void> _import(BuildContext context) async {
    final d = await Clipboard.getData('text/plain');
    final text = d?.text ?? '';
    if (!context.mounted) return;
    if (text.trim().isEmpty) {
      toast(context, '복사해 둔 내용이 없어요');
      return;
    }
    if (!await confirm(context, '복사해 둔 자료로 지금 내용을 모두 바꿉니다.\n계속할까요?', yes: '바꾸기')) return;
    final ok = store.restore(text);
    if (!context.mounted) return;
    Navigator.pop(context);
    toast(context, ok ? '가져왔어요' : '데이콕에서 내보낸 자료가 아니에요');
  }

  @override
  Widget build(BuildContext context) {
    final keeps = store.shelves.fold<int>(0, (a, s) => a + s.items.length);
    return SheetBody(title: '설정', thin: '$kAppName $kVersion', children: [
      Text('메모 ${store.memos.length} · 할 일 ${store.todos.length} · 일정 ${store.plans.length} · 보관 $keeps', style: const TextStyle(fontSize: 13, color: kSub)),
      const SizedBox(height: 6),
      const Text('지금은 적은 내용이 이 기기 안에만 저장됩니다.\nPC·새 휴대폰과 맞추기는 다음 단계에서 붙입니다.\n내보내기는 글만 옮깁니다 (사진·필기는 따라가지 않아요).', style: TextStyle(fontSize: 13, height: 1.5, color: kSub, fontWeight: FontWeight.w300)),
      const SizedBox(height: 18),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        const Text('탭 고르기', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(width: 7),
        Text('${store.tabs.length} / ${Store.maxTabs}개', style: const TextStyle(fontSize: 11.5, color: kSub, fontWeight: FontWeight.w300)),
      ]),
      const SizedBox(height: 4),
      // 켠 것(순서대로) 먼저, 꺼 둔 것은 아래
      for (final f in [for (final id in store.tabs) featOf(id), ...kFeats.where((f) => !store.hasTab(f.id))])
        Container(
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Container(width: 6, height: 26, decoration: BoxDecoration(color: store.hasTab(f.id) ? f.color : kLine, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 10),
            Icon(f.icon, size: 17, color: store.hasTab(f.id) ? kInk : kMute),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: f.name, style: TextStyle(fontWeight: FontWeight.w600, color: store.hasTab(f.id) ? kInk : kMute)),
                  TextSpan(text: '  ${f.desc}', style: const TextStyle(fontWeight: FontWeight.w300, fontSize: 11.5, color: kMute)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, letterSpacing: -0.3),
              ),
            ),
            if (f.id == 'home')
              const Padding(padding: EdgeInsets.symmetric(horizontal: 6, vertical: 12), child: Text('늘 있음', style: TextStyle(fontSize: 11.5, color: kMute)))
            else ...[
              if (store.hasTab(f.id)) ...[
                GestureDetector(onTap: () => setState(() => store.moveTab(f.id, -1)), behavior: HitTestBehavior.opaque, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: kSub))),
                GestureDetector(onTap: () => setState(() => store.moveTab(f.id, 1)), behavior: HitTestBehavior.opaque, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: kSub))),
              ],
              Toggle(
                  on: store.hasTab(f.id),
                  onTap: () {
                    final ok = store.toggleTab(f.id);
                    setState(() {});
                    if (!ok) toast(context, '탭은 ${Store.maxTabs}개까지 켤 수 있어요. 하나를 끄고 켜 주세요');
                  }),
            ],
          ]),
        ),
      const SizedBox(height: 18),
      const Text('바탕', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.crop_square_rounded, '흰색', on: !store.sky && !store.dark, onTap: () => setState(() {
              store.setSky(false);
              store.setDark(false);
            })),
        Act(Icons.cloud_outlined, '하늘', on: store.sky && !store.dark, onTap: () => setState(() {
              store.setDark(false);
              store.setSky(true);
            })),
        Act(Icons.dark_mode_outlined, '검정', on: store.dark, onTap: () => setState(() {
              store.setSky(false);
              store.setDark(true);
            })),
      ]),
      const SizedBox(height: 18),
      const Text('글자 크기', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in const [('작게', 0.9), ('보통', 1.0), ('크게', 1.12), ('아주 크게', 1.25)])
          Act(Icons.text_fields_rounded, f.$1, on: (store.font - f.$2).abs() < 0.01, onTap: () => setState(() => store.setFont(f.$2))),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: InkBtn('전체 내보내기 (복사)', line: true, onTap: () => copyText(context, jsonEncode(store.dump()), '전체 자료를 복사했어요'))),
        const SizedBox(width: 10),
        Expanded(child: InkBtn('가져오기 (붙여넣기)', line: true, onTap: () => _import(context))),
      ]),
    ]);
  }
}
