// 더 보기 — 앱 안내 · 전체 내보내기/가져오기 (지금은 이 기기에만 저장되므로 옮길 길을 둔다)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/feature.dart';
import '../core/icons.dart';
import '../core/notes.dart';
import '../core/speak.dart';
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
    // 대표님 설정 시안(11-30)의 틀: 묶음마다 상자 — 색은 모두 테마 값(아이콘도 한 가지 색)
    final feats = [for (final id in store.tabs) featOf(id), for (final id in store.icons) featOf(id), ...kFeats.where((f) => !store.uses(f.id))].where((f) => f.id != 'home').toList();
    Widget stat(String icon, String label, int n) => Expanded(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            DkIcon(icon, size: 22, color: kInk),
            const SizedBox(width: 9),
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: TextStyle(fontSize: 11.5, height: 1.2, color: kSub)),
              Text('$n', style: TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w700, color: kInk)),
            ]),
          ]),
        );
    Widget bar() => Container(width: 1, height: 26, color: kLine);
    return SheetBody(title: tr('설정'), thin: '${tr(kAppName)} $kVersion', children: [
      // 지금 적어 둔 것
      _Box(
        pad: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
        child: Row(children: [stat('memo', tr('메모'), store.memos.length), bar(), stat('todo', tr('할 일'), store.todos.length), bar(), stat('cal', tr('일정'), store.plans.length), bar(), stat('keep', tr('보관'), keeps)]),
      ),
      const SizedBox(height: 10),
      _Box(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(Icons.info_outline_rounded, size: 17, color: kSub)),
          const SizedBox(width: 9),
          Expanded(child: Text(ka(tr('지금은 적은 내용이 이 기기 안에만 저장됩니다. 내보내기는 글 전체를 복사하고, 가져오기는 복사해 둔 글을 다시 넣습니다. 사진·필기는 따라가지 않아요.')), style: TextStyle(fontSize: 12.5, height: 1.45, color: kSub, fontWeight: FontWeight.w300))),
        ]),
      ),
      const SizedBox(height: 22),
      // 기능 놓는 곳
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Text(tr('기능 놓는 곳'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.4)),
        const SizedBox(width: 8),
        Text(tr('탭 {0} / {1}개', [store.tabs.length, Store.maxTabs]), style: TextStyle(fontSize: 11.5, color: kSub, fontWeight: FontWeight.w300)),
        const Spacer(),
        GestureDetector(
          onTap: () async {
            if (!await confirm(context, tr('기능 놓는 곳을 처음 상태로 돌릴까요?'), yes: tr('초기화'))) return;
            setState(() => store.resetPlaces());
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 13, 6),
            decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLineDark, width: 1)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.refresh_rounded, size: 14, color: kSub),
              const SizedBox(width: 4),
              Text(tr('초기화'), style: TextStyle(fontSize: 12, color: kInk)),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 4),
      Text(ka(tr('탭 = 오른쪽 색인 · 홈 = 홈 화면에 아이콘 · 끔 = 안 씀')), style: TextStyle(fontSize: 11.5, height: 1.4, color: kMute, fontWeight: FontWeight.w300)),
      const SizedBox(height: 8),
      // 탭(순서대로) → 홈 아이콘 → 끈 것. 홈은 늘 맨 위 탭이라 줄을 두지 않는다 (대표님 11-29)
      _Box(
        pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Column(children: [
          for (var i = 0; i < feats.length; i++)
            Container(
              decoration: BoxDecoration(border: i == feats.length - 1 ? null : Border(bottom: BorderSide(color: kLine, width: 1))),
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Builder(builder: (_) {
                final f = feats[i];
                final uses = store.uses(f.id);
                final isTab = store.hasTab(f.id);
                return Row(children: [
                  // 아이콘 칸 (옅은 바탕 · 한 가지 색)
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: uses ? kSoft : Colors.transparent, borderRadius: BorderRadius.circular(9)),
                    child: DkIcon(f.id, size: 18, color: uses ? kSecInk : kMute, fallback: f.icon),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: tr(f.name), style: TextStyle(fontWeight: FontWeight.w700, color: uses ? kInk : kMute)),
                        TextSpan(text: '  ${tr(f.desc)}', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 11.5, color: kMute)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, letterSpacing: -0.3),
                    ),
                  ),
                  // 순서: 탭은 탭끼리, 홈 아이콘은 홈 아이콘끼리
                  if (uses) ...[
                    GestureDetector(onTap: () => setState(() => isTab ? store.moveTab(f.id, -1) : store.moveIcon(f.id, -1)), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5), child: Icon(Icons.keyboard_arrow_up_rounded, size: 20, color: kSub))),
                    GestureDetector(onTap: () => setState(() => isTab ? store.moveTab(f.id, 1) : store.moveIcon(f.id, 1)), behavior: HitTestBehavior.opaque, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5), child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: kSub))),
                    const SizedBox(width: 5),
                  ],
                  // 놓는 곳 세 가지 (둥근 칸)
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(17), border: Border.all(color: kLineDark, width: 1)),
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
                            width: 34,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: store.placeOf(f.id) == w.$1 ? kInk : null, borderRadius: BorderRadius.circular(13)),
                            child: Text(tr(w.$2), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: store.placeOf(f.id) == w.$1 ? FontWeight.w700 : FontWeight.w400, color: store.placeOf(f.id) == w.$1 ? kOnInk : kSub)),
                          ),
                        ),
                    ]),
                  ),
                ]);
              }),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      // 언어 · 테마 (나란히)
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            flex: 3,
            child: _Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _BoxHead(Icons.language_rounded, tr('언어')),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Act(Icons.smartphone_outlined, tr('자동'), on: store.lang == 'auto', onTap: () => setState(() => store.setLang('auto'))),
                  for (final l in kLangs) Act(Icons.language_outlined, l.$2, on: store.lang == l.$1, onTap: () => setState(() => store.setLang(l.$1))),
                ]),
              ]),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: _Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _BoxHead(Icons.palette_outlined, tr('테마')),
                const SizedBox(height: 10),
                // 테마는 따로 열리는 창에서 미리보기를 보고 고른다 (대표님 11-29)
                Act(Icons.palette_outlined, '${tr(gSkin.name)}  ›', onTap: () => openSkins(context).then((_) => setState(() {}))),
              ]),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      // 잠금: 한 줄로 두고, 누르면 창이 따로 열린다
      GestureDetector(
        onTap: () => openSheet(context, SheetBody(title: tr('잠금'), children: const [LockSettings()])).then((_) {
          if (mounted) setState(() {});
        }),
        behavior: HitTestBehavior.opaque,
        child: _Box(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Flexible(child: _BoxHead(store.hasPin ? Icons.lock_rounded : Icons.lock_outline_rounded, tr('잠금'))),
                  if (store.hasPin) Padding(padding: const EdgeInsets.only(left: 8), child: Text(store.lockAll ? tr('앱 전체') : tr('{0}개 잠금', [store.lockIds.length]), style: TextStyle(fontSize: 11.5, color: kBlue, fontWeight: FontWeight.w600))),
                ]),
                const SizedBox(height: 5),
                Text(ka(tr('비밀번호를 정하면 앱 전체나, 일기·입출금처럼 고른 기능만 잠글 수 있어요.')), style: TextStyle(fontSize: 12, height: 1.4, color: kSub, fontWeight: FontWeight.w300)),
              ]),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 20, color: kSub),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      const _Box(child: NoteSettings()),
      const SizedBox(height: 10),
      const _Box(child: VoiceSettings()),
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
            // 기본 크기가 가운데 (대표님 11-30). 왼쪽 끝 80% · 오른쪽 끝 175% — 양쪽 폭이 달라 가운데를 기준으로 따로 나눈다
            child: Slider(
              value: _fontPos(store.font),
              min: -1,
              max: 1,
              divisions: 12,
              onChanged: (v) => setState(() {
                store.font = _fontOf(v);
                store.refresh();
              }),
              onChangeEnd: (v) => store.setFont(_fontOf(v)),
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


/// 알림 설정 — 아침 보고 · 미리 챙기기 (대표님 11-30). 하나씩 끄고 켤 수 있게.
class NoteSettings extends StatefulWidget {
  const NoteSettings({super.key});
  @override
  State<NoteSettings> createState() => _NoteSettingsState();
}

class _NoteSettingsState extends State<NoteSettings> {
  String get _time => '${two(store.briefAt ~/ 60)}:${two(store.briefAt % 60)}';

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: store.briefAt ~/ 60, minute: store.briefAt % 60), helpText: tr('몇 시에 알릴까요?'));
    if (t == null || !mounted) return;
    setState(() => store.setNote(briefAt: t.hour * 60 + t.minute));
  }

  /// 고르는 칸 한 줄 (값, 이름)
  Widget _seg(List<(int, String)> items, int value, void Function(int) pick) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
        child: Row(children: [
          for (final w in items)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => pick(w.$1)),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 32,
                  alignment: Alignment.center,
                  color: value == w.$1 ? kInk : null,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(w.$2, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: value == w.$1 ? FontWeight.w700 : FontWeight.w400, color: value == w.$1 ? kOnInk : kSub)))),
                ),
              ),
            ),
        ]),
      );

  Widget _label(String t, String thin) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: t, style: TextStyle(fontWeight: FontWeight.w600, color: kInk)),
          TextSpan(text: '  $thin', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 11.5, color: kMute)),
        ]), style: const TextStyle(fontSize: 13.5, letterSpacing: -0.3)),
      );

  @override
  Widget build(BuildContext context) {
    final b = briefOf(DateTime.now());
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr('알림'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 10),
      // 아침 보고
      Row(children: [
        Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(tr('아침 보고'), maxLines: 1, style: TextStyle(fontSize: 13.5, letterSpacing: -0.3, fontWeight: FontWeight.w600, color: kInk)))),
        if (store.brief) ...[
          GestureDetector(
            onTap: _pickTime,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 10, 6),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: _time, style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                TextSpan(text: '  ${tr('시각 바꾸기')}', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 11.5, color: kSub)),
              ]), style: const TextStyle(fontSize: 14)),
            ),
          ),
        ],
        SizedBox(width: 92, child: Padding(padding: const EdgeInsets.only(bottom: 6), child: _seg([(1, tr('켬')), (0, tr('끔'))], store.brief ? 1 : 0, (v) => store.setNote(brief: v == 1)))),
      ]),
      if (store.brief)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
          decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine, width: 1)),
          child: b == null
              ? Text(tr('오늘은 알릴 것이 없어요. 그런 날은 보내지 않습니다.'), style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w300, color: kMute))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.$1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kSub)),
                  const SizedBox(height: 2),
                  Text(b.$2, style: TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600, color: kInk)),
                ]),
        ),
      const SizedBox(height: 12),
      _label(tr('일정 미리 알림'), tr('시간을 적은 일정')),
      _seg([(0, tr('제시간')), (10, leadLabel(10)), (30, leadLabel(30)), (60, leadLabel(60))], store.planLead, (v) => store.setNote(planLead: v)),
      const SizedBox(height: 14),
      _label(tr('기념일 미리 알림'), tr('그날 아침 9시에도 알립니다')),
      _seg([(0, tr('그날만')), (1, tr('하루 전')), (3, tr('사흘 전')), (7, tr('일주일 전'))], store.annivLead, (v) => store.setNote(annivLead: v)),
      const SizedBox(height: 8),
      Text(ka(tr('잠가 둔 기능은 알림에 내용을 적지 않고 건수만 알립니다. 알림은 휴대폰 앱에서만 옵니다.')), style: TextStyle(fontSize: 11.5, height: 1.4, color: kMute, fontWeight: FontWeight.w300)),
    ]);
  }
}


/// 음성 안내 설정 (대표님 11-30). 기본은 꺼짐 — 켠 사람만 쓴다.
class VoiceSettings extends StatefulWidget {
  const VoiceSettings({super.key});
  @override
  State<VoiceSettings> createState() => _VoiceSettingsState();
}

class _VoiceSettingsState extends State<VoiceSettings> {
  bool? _has; // 이 언어 목소리가 휴대폰에 있는가

  @override
  void initState() {
    super.initState();
    Speak.hasVoice(again: true).then((v) {
      if (mounted) setState(() => _has = v);
    });
  }

  Widget _onOff(bool v, void Function(bool) pick) => Container(
        width: 92,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
        child: Row(children: [
          for (final w in [(true, tr('켬')), (false, tr('끔'))])
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => pick(w.$1)),
                behavior: HitTestBehavior.opaque,
                child: Container(height: 32, alignment: Alignment.center, color: v == w.$1 ? kInk : null, child: Text(w.$2, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: v == w.$1 ? FontWeight.w700 : FontWeight.w400, color: v == w.$1 ? kOnInk : kSub))),
              ),
            ),
        ]),
      );

  Widget _row(String t, String thin, bool v, void Function(bool) pick) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(t, style: TextStyle(fontSize: 13.5, letterSpacing: -0.3, fontWeight: FontWeight.w600, color: kInk)),
              if (thin.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(ka(thin), style: TextStyle(fontSize: 11.5, height: 1.35, fontWeight: FontWeight.w300, color: kMute))),
            ]),
          ),
          const SizedBox(width: 10),
          _onOff(v, pick),
        ]),
      );

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('음성 안내'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(height: 10),
        _row(tr('글자 읽어 주기'), tr('휴대폰에 들어 있는 목소리로 읽습니다. 인터넷이 없어도 됩니다.'), store.voice, (v) => store.setVoice(on: v)),
        if (store.voice && _has == false)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine, width: 1)),
            child: Text(ka(tr('이 휴대폰에 이 언어로 읽어 줄 목소리가 없어 읽지 않습니다. 휴대폰 설정의 「글자 읽어 주기(TTS)」에서 목소리를 받아 주세요.')), style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w300, color: kSub)),
          ),
        if (store.voice) ...[
          _row(tr('아침 보고 읽기'), tr('아침 보고 시각에 오늘 일정과 할 일을 읽습니다.'), store.voiceBrief, (v) => store.setVoice(brief: v)),
          _row(tr('알람 내용 읽기'), tr('알람 시각에 알람 이름을 읽습니다.'), store.voiceAlarm, (v) => store.setVoice(alarm: v)),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(child: Text(tr('읽는 속도'), style: TextStyle(fontSize: 13.5, letterSpacing: -0.3, fontWeight: FontWeight.w600, color: kInk))),
            Container(
              width: 190,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLineDark, width: 1)),
              child: Row(children: [
                for (final w in [(0, tr('느리게')), (1, tr('보통 속도')), (2, tr('빠르게'))])
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => store.setVoice(rate: w.$1));
                        Speak.say(tr('이 속도로 읽어 드립니다.'));
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(height: 32, alignment: Alignment.center, color: store.voiceRate == w.$1 ? kInk : null, child: Text(w.$2, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12.5, fontWeight: store.voiceRate == w.$1 ? FontWeight.w700 : FontWeight.w400, color: store.voiceRate == w.$1 ? kOnInk : kSub))),
                    ),
                  ),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Text(ka(tr('앱이 켜져 있을 때 읽습니다. 잠가 둔 기능과 보관함은 읽지 않습니다. 읽는 중에 화면을 누르면 바로 멈춥니다. 메모·일정을 열면 「듣기」 단추가 보입니다.')), style: TextStyle(fontSize: 11.5, height: 1.4, color: kMute, fontWeight: FontWeight.w300)),
        ],
      ]);
}

/// 글자 크기 막대: 자리(-1 … 0 … 1) ↔ 배율(0.8 … 1.0 … 1.75)
double _fontOf(double t) => double.parse((t <= 0 ? 1 + 0.2 * t : 1 + 0.75 * t).toStringAsFixed(3));
double _fontPos(double f) => (f <= 1 ? (f - 1) / 0.2 : (f - 1) / 0.75).clamp(-1.0, 1.0).toDouble();

/// 설정의 한 묶음 상자 (둥근 모서리 · 1px 옅은 선 · 옅고 고른 그림자)
class _Box extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  const _Box({required this.child, this.pad = const EdgeInsets.fromLTRB(14, 13, 14, 13)});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: pad,
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine, width: 1), boxShadow: kShadow),
        child: child,
      );
}

/// 상자 머리: 작은 그림 + 이름
class _BoxHead extends StatelessWidget {
  final IconData icon;
  final String label;
  const _BoxHead(this.icon, this.label);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: kInk),
        const SizedBox(width: 7),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3))),
      ]);
}
