// 더 보기 — 앱 안내 · 전체 내보내기/가져오기 (지금은 이 기기에만 저장되므로 옮길 길을 둔다)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    return SheetBody(title: kAppName, thin: '$kAppSub · $kVersion', children: [
      Text('메모 ${store.memos.length} · 할 일 ${store.todos.length} · 일정 ${store.plans.length} · 보관 $keeps', style: const TextStyle(fontSize: 13, color: kSub)),
      const SizedBox(height: 10),
      const Text('지금은 적은 내용이 이 기기 안에만 저장됩니다.\n휴대폰을 바꾸거나 PC에서 같이 쓰는 기능은 다음 단계에서 붙입니다.', style: TextStyle(fontSize: 13, height: 1.5, color: kSub, fontWeight: FontWeight.w300)),
      const SizedBox(height: 16),
      const Text('바탕', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      Row(children: [
        Act(Icons.crop_square_rounded, '흰색', on: !store.sky, onTap: () => setState(() => store.setSky(false))),
        const SizedBox(width: 8),
        Act(Icons.cloud_outlined, '하늘', on: store.sky, onTap: () => setState(() => store.setSky(true))),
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
