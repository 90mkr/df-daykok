// 더 보기 — 앱 안내 · 전체 내보내기/가져오기 (지금은 이 기기에만 저장되므로 옮길 길을 둔다)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/feature.dart';
import '../core/store.dart';
import 'lock.dart';
import 'skins.dart';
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
      toast(context, tr('복사해 둔 내용이 없어요'));
      return;
    }
    if (!await confirm(context, tr('복사해 둔 자료로 지금 내용을 모두 바꿉니다.\n계속할까요?'), yes: tr('바꾸기'))) return;
    final ok = store.restore(text);
    if (!context.mounted) return;
    Navigator.pop(context);
    toast(context, ok ? tr('가져왔어요') : tr('데이콕에서 내보낸 자료가 아니에요'));
  }

  @override
  Widget build(BuildContext context) {
    final keeps = store.shelves.fold<int>(0, (a, s) => a + s.items.length);
    return SheetBody(title: tr('설정'), thin: '${tr(kAppName)} $kVersion', children: [
      Text(tr('메모 {0} · 할 일 {1} · 일정 {2} · 보관 {3}', [store.memos.length, store.todos.length, store.plans.length, keeps]), style: TextStyle(fontSize: 13, color: kSub)),
      const SizedBox(height: 6),
      Text(ka(tr('지금은 적은 내용이 이 기기 안에만 저장됩니다. 내보내기는 글 전체를 복사하고, 가져오기는 복사해 둔 글을 다시 넣습니다. 사진·필기는 따라가지 않아요.')), style: TextStyle(fontSize: 13, height: 1.5, color: kSub, fontWeight: FontWeight.w300)),
      const SizedBox(height: 18),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(tr('기능 놓는 곳'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(width: 7),
        Text(tr('탭 {0} / {1}개', [store.tabs.length, Store.maxTabs]), style: TextStyle(fontSize: 11.5, color: kSub, fontWeight: FontWeight.w300)),
      ]),
      const SizedBox(height: 3),
      Text(ka(tr('탭 = 오른쪽 색인 · 홈 = 홈 화면에 아이콘 · 끔 = 안 씀')), style: TextStyle(fontSize: 11.5, height: 1.4, color: kMute, fontWeight: FontWeight.w300)),
      const SizedBox(height: 4),
      // 탭(순서대로) → 홈 아이콘 → 끈 것
      // 홈은 늘 맨 위 탭이라 고를 것이 없으므로 줄을 두지 않는다 (대표님 11-29)
      for (final f in [for (final id in store.tabs) featOf(id), for (final id in store.icons) featOf(id), ...kFeats.where((f) => !store.uses(f.id))].where((f) => f.id != 'home'))
        Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Container(width: 6, height: 26, decoration: BoxDecoration(color: store.hasTab(f.id) ? kTab : kLine, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 10),
            Icon(f.icon, size: 17, color: store.uses(f.id) ? kInk : kMute),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: tr(f.name), style: TextStyle(fontWeight: FontWeight.w600, color: store.uses(f.id) ? kInk : kMute)),
                  TextSpan(text: '  ${tr(f.desc)}', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 11.5, color: kMute)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, letterSpacing: -0.3),
              ),
            ),
            if (f.id == 'home')
              Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7), child: Text(tr('고정'), style: TextStyle(fontSize: 11.5, color: kMute)))
            else ...[
              if (store.hasTab(f.id)) ...[
                GestureDetector(onTap: () => setState(() => store.moveTab(f.id, -1)), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5), child: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: kSub))),
                GestureDetector(onTap: () => setState(() => store.moveTab(f.id, 1)), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5), child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: kSub))),
                const SizedBox(width: 4),
              ],
              // 놓는 곳 세 가지
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final w in const [('tab', '탭'), ('icon', '홈'), ('off', '끔')])
                    GestureDetector(
                      onTap: () {
                        final ok = store.setPlaceOf(f.id, w.$1);
                        setState(() {});
                        if (!ok) toast(context, tr('탭은 {0}개까지 켤 수 있어요. 하나를 끄고 켜 주세요', [Store.maxTabs]));
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 36,
                        height: 30,
                        alignment: Alignment.center,
                        color: store.placeOf(f.id) == w.$1 ? kInk : null,
                        child: Text(tr(w.$2), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: store.placeOf(f.id) == w.$1 ? FontWeight.w700 : FontWeight.w400, color: store.placeOf(f.id) == w.$1 ? kOnInk : kSub)),
                      ),
                    ),
                ]),
              ),
            ],
          ]),
        ),
      const SizedBox(height: 18),
      Text(tr('언어'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.smartphone_outlined, tr('자동'), on: store.lang == 'auto', onTap: () => setState(() => store.setLang('auto'))),
        for (final l in kLangs) Act(Icons.language_outlined, l.$2, on: store.lang == l.$1, onTap: () => setState(() => store.setLang(l.$1))),
      ]),
      const SizedBox(height: 18),
      Text(tr('테마'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      // 테마는 따로 열리는 창에서 미리보기를 보고 고른다 (대표님 11-29)
      Align(alignment: Alignment.centerLeft, child: Act(Icons.palette_outlined, '${tr(gSkin.name)}  ›', onTap: () => openSkins(context).then((_) => setState(() {})))),
      const SizedBox(height: 18),
      const LockSettings(),
      const SizedBox(height: 18),
      Text(tr('글자 크기'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      // 가로로 밀어서 조절 (대표님 11-29). 밀면 뒤 화면 글자가 바로 따라 바뀐다.
      Row(children: [
        Text(tr('가'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 13, color: kSub)),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: kInk,
              inactiveTrackColor: kLineDark,
              thumbColor: kInk,
              overlayColor: kInk.withValues(alpha: 0.08),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              value: store.font.clamp(0.8, 1.4),
              min: 0.8,
              max: 1.4,
              divisions: 12,
              onChanged: (v) => setState(() {
                store.font = v;
                store.refresh();
              }),
              onChangeEnd: (v) => store.setFont(v),
            ),
          ),
        ),
        Text(tr('가'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: kInk)),
      ]),
      Row(children: [
        Expanded(child: Text((store.font - 1.0).abs() < 0.03 ? tr('지금: 기본 크기') : tr('지금: 기본의 {0}%', [(store.font * 100).round()]), style: TextStyle(fontSize: 12, color: kSub, fontWeight: FontWeight.w300))),
        if ((store.font - 1.0).abs() >= 0.03) GestureDetector(onTap: () => setState(() => store.setFont(1.0)), behavior: HitTestBehavior.opaque, child: Padding(padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2), child: Text(tr('기본으로'), style: TextStyle(fontSize: 12, color: kBlue)))),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: InkBtn(tr('내보내기'), line: true, onTap: () => copyText(context, jsonEncode(store.dump()), tr('전체 자료를 복사했어요')))),
        const SizedBox(width: 10),
        Expanded(child: InkBtn(tr('가져오기'), line: true, onTap: () => _import(context))),
      ]),
    ]);
  }
}
