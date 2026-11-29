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
      toast(context, tr('복사해 둔 내용이 없어요'));
      return;
    }
    if (!await confirm(context, tr('복사해 둔 자료로 지금 내용을 모두 바꿉니다.\n계속할까요?'), yes: tr('바꾸기'))) return;
    final ok = store.restore(text);
    if (!context.mounted) return;
    Navigator.pop(context);
    toast(context, ok ? tr('가져왔어요') : tr('데이콕에서 내보낸 자료가 아니에요'));
  }

  // 테마 고르기: 흰색·하늘·검정은 기본 테마의 바탕, 그 밖은 꾸민 테마
  void _look(String skin, bool sky, bool dark) => setState(() {
        store.setSky(sky);
        store.setDark(dark);
        store.setSkin(skin);
      });

  @override
  Widget build(BuildContext context) {
    final keeps = store.shelves.fold<int>(0, (a, s) => a + s.items.length);
    return SheetBody(title: tr('설정'), thin: '${tr(kAppName)} $kVersion', children: [
      Text(tr('메모 {0} · 할 일 {1} · 일정 {2} · 보관 {3}', [store.memos.length, store.todos.length, store.plans.length, keeps]), style: TextStyle(fontSize: 13, color: kSub)),
      const SizedBox(height: 6),
      Text(ka(tr('지금은 적은 내용이 이 기기 안에만 저장됩니다. 내보내기는 글 전체를 복사하고, 가져오기는 복사해 둔 글을 다시 넣습니다. 사진·필기는 따라가지 않아요.')), style: TextStyle(fontSize: 13, height: 1.5, color: kSub, fontWeight: FontWeight.w300)),
      const SizedBox(height: 18),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(tr('탭 고르기'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(width: 7),
        Text(tr('{0} / {1}개', [store.tabs.length, Store.maxTabs]), style: TextStyle(fontSize: 11.5, color: kSub, fontWeight: FontWeight.w300)),
      ]),
      const SizedBox(height: 4),
      // 켠 것(순서대로) 먼저, 꺼 둔 것은 아래
      for (final f in [for (final id in store.tabs) featOf(id), ...kFeats.where((f) => !store.hasTab(f.id))])
        Container(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Container(width: 6, height: 26, decoration: BoxDecoration(color: store.hasTab(f.id) ? kTab : kLine, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 10),
            Icon(f.icon, size: 17, color: store.hasTab(f.id) ? kInk : kMute),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: tr(f.name), style: TextStyle(fontWeight: FontWeight.w600, color: store.hasTab(f.id) ? kInk : kMute)),
                  TextSpan(text: '  ${tr(f.desc)}', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 11.5, color: kMute)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, letterSpacing: -0.3),
              ),
            ),
            if (f.id == 'home')
              Padding(padding: EdgeInsets.symmetric(horizontal: 6, vertical: 12), child: Text(tr('고정'), style: TextStyle(fontSize: 11.5, color: kMute)))
            else ...[
              if (store.hasTab(f.id)) ...[
                GestureDetector(onTap: () => setState(() => store.moveTab(f.id, -1)), behavior: HitTestBehavior.opaque, child: Padding(padding: EdgeInsets.all(6), child: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: kSub))),
                GestureDetector(onTap: () => setState(() => store.moveTab(f.id, 1)), behavior: HitTestBehavior.opaque, child: Padding(padding: EdgeInsets.all(6), child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: kSub))),
              ],
              Toggle(
                  on: store.hasTab(f.id),
                  onTap: () {
                    final ok = store.toggleTab(f.id);
                    setState(() {});
                    if (!ok) toast(context, tr('탭은 {0}개까지 켤 수 있어요. 하나를 끄고 켜 주세요', [Store.maxTabs]));
                  }),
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
      Wrap(spacing: 8, runSpacing: 8, children: [
        Act(Icons.crop_square_rounded, tr('흰색'), on: store.skin == 'basic' && !store.sky && !store.dark, onTap: () => _look('basic', false, false)),
        Act(Icons.cloud_outlined, tr('하늘'), on: store.skin == 'basic' && store.sky && !store.dark, onTap: () => _look('basic', true, false)),
        Act(Icons.dark_mode_outlined, tr('검정'), on: store.skin == 'basic' && store.dark, onTap: () => _look('basic', false, true)),
        // 꾸민 테마 (유료 예정 — 지금은 시험으로 열어 둠)
        for (final k in kSkins.skip(1)) Act(Icons.auto_stories_outlined, tr(k.name), on: store.skin == k.id, onTap: () => _look(k.id, false, false)),
      ]),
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
