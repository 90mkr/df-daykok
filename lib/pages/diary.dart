// 일기 — 하루에 한 편. 오늘 일기를 맨 위에, 지난 일기는 달별로 넘겨 본다.
// 메모가 「탁 적는 것」이라면 일기는 「하루를 돌아보며 쓰는 것」: 날짜가 주인공, 기분 하나, 사진·필기.
import 'package:flutter/material.dart';

import '../core/att.dart';
import '../core/deco.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'draw.dart';
import 'memo.dart' show pickPhoto;

/// 기분 — 저장 번호(1~8)는 그대로 두고 보이는 순서만 정한다 (옛 일기 1~5 는 뜻이 같음).
/// 얼굴은 입체 그림(assets/art/mood_번호.webp, 힉스필드 — 대표님 12-09), 그림이 없으면 가는 선 얼굴.
const kMoods = <(int, IconData, String)>[
  (1, Icons.sentiment_very_satisfied_outlined, '아주 좋음'),
  (2, Icons.sentiment_satisfied_outlined, '좋음'),
  (6, Icons.favorite_border_rounded, '설렘'),
  (3, Icons.sentiment_neutral_outlined, '보통'),
  (7, Icons.bedtime_outlined, '피곤'),
  (4, Icons.sentiment_dissatisfied_outlined, '별로'),
  (5, Icons.sentiment_very_dissatisfied_outlined, '힘듦'),
  (8, Icons.mood_bad_outlined, '화남'),
];

(int, IconData, String)? _mood(int m) {
  for (final k in kMoods) {
    if (k.$1 == m) return k;
  }
  return null;
}

bool hasMood(int m) => _mood(m) != null;
String moodName(int m) => _mood(m) == null ? '' : tr(_mood(m)!.$3);

/// 기분 얼굴 (없으면 빈칸)
class MoodFace extends StatelessWidget {
  final int mood;
  final double size;
  final Color? lineColor; // 그림이 없을 때 선 얼굴 색
  const MoodFace(this.mood, {super.key, this.size = 18, this.lineColor});
  @override
  Widget build(BuildContext context) {
    final k = _mood(mood);
    if (k == null) return SizedBox(width: size, height: size);
    return Image.asset('assets/art/mood_${k.$1}.webp', width: size, height: size, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => Icon(k.$2, size: size, color: lineColor ?? kInk));
  }
}

/// 그날 일기 열기 (없으면 새로)
void openDiary(BuildContext context, DateTime day) => openSheet(context, DiarySheet(ymd(day)));

class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});
  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> _other() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: now, firstDate: DateTime(now.year - 30), lastDate: now, helpText: tr('어느 날 일기인가요?'));
    if (d == null || !mounted) return;
    openDiary(context, d);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) {
          final now = DateTime.now();
          final today = store.diaryOn(ymd(now));
          final key = '${_month.year}-${two(_month.month)}';
          final list = store.diaries.where((d) => d.day.startsWith(key) && d.day != ymd(now)).toList()..sort((a, b) => b.day.compareTo(a.day));
          final isNow = _month.year == now.year && _month.month == now.month;
          return ListView(
            padding: const EdgeInsets.fromLTRB(kPad, 30, kPadR, 60),
            children: [
              Head(tr('일기'), thin: store.diaries.isEmpty ? '' : tr('{0}편', [store.diaries.length])),
              const SizedBox(height: 20),
              // 오늘
              GestureDetector(
                onTap: () => openDiary(context, now),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                  decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLineDark, width: 1), boxShadow: kShadow),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(tr('오늘'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kBlue)),
                      const SizedBox(width: 7),
                      Text('${now.month}.${now.day} ${wk(now)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: kSub)),
                      const Spacer(),
                      if (hasMood(today?.mood ?? 0)) MoodFace(today!.mood, size: 22),
                    ]),
                    const SizedBox(height: 9),
                    if (today == null)
                      Row(children: [
                        Icon(Icons.edit_outlined, size: 17, color: kInk),
                        const SizedBox(width: 7),
                        Text(tr('오늘 일기 쓰기'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk, letterSpacing: -0.4)),
                      ])
                    else ...[
                      if (today.text.isNotEmpty) Text(ka(today.text), maxLines: 6, overflow: TextOverflow.ellipsis, style: decoStyle(TextStyle(fontSize: 15, height: 1.5, color: kInk, letterSpacing: -0.3), today.font, today.ink)),
                      if (today.atts.isNotEmpty) Padding(padding: EdgeInsets.only(top: today.text.isEmpty ? 0 : 10), child: AttStrip(today.atts)),
                    ],
                  ]),
                ),
              ),
              const SizedBox(height: 26),
              // 달 넘기기
              Row(children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: monthName(_month.month), style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: '  ${_month.year}', style: TextStyle(fontWeight: FontWeight.w300, color: kSub, fontSize: 12.5)),
                ]), style: TextStyle(fontSize: 16, color: kInk, letterSpacing: -0.4)),
                const Spacer(),
                _Arrow(Icons.chevron_left_rounded, () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
                _Arrow(Icons.chevron_right_rounded, isNow ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
              ]),
              const SizedBox(height: 6),
              Divider(height: 1, thickness: 1, color: kLine),
              if (list.isEmpty)
                Empty(isNow && today == null && store.diaries.isEmpty ? tr('하루를 돌아보며 한 편씩 써 보세요.\n사진과 필기도 붙일 수 있어요.') : tr('이 달에 쓴 다른 일기가 없어요.')),
              for (final d in list) _DiaryRow(d),
              const SizedBox(height: 14),
              Align(alignment: Alignment.centerLeft, child: Act(Icons.event_outlined, tr('다른 날 일기 쓰기'), onTap: _other)),
            ],
          );
        },
      );
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _Arrow(this.icon, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6), child: Icon(icon, size: 24, color: onTap == null ? kLineDark : kInk)),
      );
}

// 한 편: 왼쪽에 날짜(크게)·요일, 오른쪽에 글
class _DiaryRow extends StatelessWidget {
  final Diary d;
  const _DiaryRow(this.d);
  @override
  Widget build(BuildContext context) {
    final day = parseYmd(d.day);
    final red = day.weekday == 7;
    return GestureDetector(
      onTap: () => openDiary(context, day),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kLine, width: 1))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 46,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${day.day}', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700, height: 1, letterSpacing: -1, color: red ? kRed : kInk)),
              const SizedBox(height: 4),
              Text(wk(day), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: kSub)),
              if (hasMood(d.mood)) Padding(padding: const EdgeInsets.only(top: 7), child: MoodFace(d.mood, size: 22, lineColor: kSub)),
            ]),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (d.text.isNotEmpty) Text(ka(d.text), maxLines: 4, overflow: TextOverflow.ellipsis, style: decoStyle(TextStyle(fontSize: 15, height: 1.5, color: kInk, letterSpacing: -0.3), d.font, d.ink)),
              if (d.atts.isNotEmpty) Padding(padding: EdgeInsets.only(top: d.text.isEmpty ? 2 : 9), child: AttStrip(d.atts)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class DiarySheet extends StatefulWidget {
  final String day;
  const DiarySheet(this.day, {super.key});
  @override
  State<DiarySheet> createState() => _DiarySheetState();
}

class _DiarySheetState extends State<DiarySheet> {
  late final Diary d = store.diaryOn(widget.day) ?? Diary(id: store.newId(), day: widget.day, text: '', at: DateTime.now().millisecondsSinceEpoch);
  late final _c = TextEditingController(text: d.text);
  late bool _deco = d.font.isNotEmpty || d.ink != 0; // 꾸미기 줄 펼침

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String get _text => _c.text.trim();
  bool get _empty => _text.isEmpty && d.atts.isEmpty && d.mood == 0;

  void _save() {
    d.text = _text;
    if (_empty) {
      store.removeDiary(d);
    } else {
      store.putDiary(d);
    }
    Navigator.pop(context);
  }

  /// 필기는 다시 열어 이어 쓰고, 사진은 크게 보기
  Future<void> _openAtt(String a) async {
    if (!a.startsWith('d')) return viewAtt(context, a);
    final n = await editDrawAtt(context, a);
    if (n == null || !mounted) return;
    setState(() {
      final i = d.atts.indexOf(a);
      if (i >= 0) d.atts[i] = n;
    });
    d.text = _text;
    store.putDiary(d);
  }

  Future<void> _add(bool draw) async {
    if (d.atts.length >= kMaxAtts) {
      toast(context, tr('일기 한 편에 {0}장까지 붙일 수 있어요', [kMaxAtts]));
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
    // 붙인 것은 바로 저장해 둔다 (창을 그냥 닫아도 사진이 떠돌지 않게)
    setState(() => d.atts.add(nid));
    d.text = _text;
    store.putDiary(d);
  }

  Future<void> _delete() async {
    if (!await confirm(context, tr('이 일기를 지울까요?'))) return;
    if (!mounted) return;
    for (final a in d.atts) {
      dropAtt(a);
    }
    store.removeDiary(d);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final day = parseYmd(d.day);
    return SheetBody(
      title: tr('일기'),
      thin: tr('{0}월 {1}일 {2}', [day.month, day.day, wkLong(day)]),
      children: [
        // 기분: 하나만 (다시 누르면 지움). 여덟 가지를 네 개씩 두 줄 — 고른 것만 또렷하게
        Wrap(children: [
          for (final k in kMoods)
            FractionallySizedBox(
              widthFactor: 0.25,
              child: GestureDetector(
                onTap: () => setState(() => d.mood = d.mood == k.$1 ? 0 : k.$1),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(children: [
                    AnimatedScale(
                      scale: d.mood == k.$1 ? 1.12 : 1,
                      duration: const Duration(milliseconds: 160),
                      child: AnimatedOpacity(opacity: d.mood == 0 || d.mood == k.$1 ? 1 : 0.4, duration: const Duration(milliseconds: 160), child: MoodFace(k.$1, size: 36, lineColor: d.mood == k.$1 ? kBlue : kMute)),
                    ),
                    const SizedBox(height: 4),
                    Text(tr(k.$3), maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 11.5, fontWeight: d.mood == k.$1 ? FontWeight.w700 : FontWeight.w400, color: d.mood == k.$1 ? kBlue : kMute)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        Field(controller: _c, minLines: 7, maxLines: 14, hint: tr('오늘 하루는 어땠나요?'), autofocus: d.text.isEmpty && d.atts.isEmpty, look: (t) => decoStyle(t, d.font, d.ink)),
        if (_deco) ...[
          const SizedBox(height: 10),
          DecoBar(font: d.font, ink: d.ink, onChange: (f, i) => setState(() {
                d.font = f;
                d.ink = i;
              })),
        ],
        if (d.atts.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in d.atts)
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
                      setState(() => d.atts.remove(a));
                      dropAtt(a);
                      store.putDiary(d);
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
          if (_text.isNotEmpty) Act(Icons.copy_rounded, tr('복사'), onTap: () => copyText(context, _text)),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          if (store.diaryOn(d.day) != null) ...[InkBtn(tr('지우기'), line: true, color: kRed, onTap: _delete), const SizedBox(width: 10)],
          Expanded(child: InkBtn(tr('저장'), onTap: _save)),
        ]),
      ],
    );
  }
}
