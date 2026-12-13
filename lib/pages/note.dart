// 노트 쓰기 — 대표님 12-12: 그리기가 주가 아니라 「글로 쓰는 노트」가 주.
// 제목 + 내용(글) 위에 배경·스티커·목록(체크·점·번호)·사진·그리기·말로 적기를 얹는다.
// 그리기(draw.dart)는 이 화면의 한 도구 — 누르면 오늘 만든 필기 화면이 열린다.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core/savepic.dart';
import '../core/att.dart';
import '../core/deco.dart';
import '../core/l10n.dart';
import '../core/rich.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/voice.dart';
import 'draw.dart';
import 'memo.dart';

/// 노트 열기 (새 노트 · 있던 메모 모두)
Future<void> openNote(BuildContext context, Memo m, {String tool = ''}) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => NotePage(m, tool: tool)));

/// 화면 확인용 예시 노트 (?note=demo · bg · sticker · list · text) — 저장하지 않음
void openNoteDemo(BuildContext context, String q) {
  final ko = isKo;
  final m = Memo(
    id: 'demo',
    at: DateTime.now().millisecondsSinceEpoch,
    name: ko ? '주말 캠핑 준비' : 'Weekend camping',
    text: ko ? '토요일 아침 9시 출발.\n\n☑ 텐트·침낭 챙기기\n☐ 장 보기 — 고기, 채소\n☐ 보조 배터리 충전\n\n• 비 오면 실내 캠핑장으로\n• 돌아오는 길에 세차' : 'Leave Saturday 9am.\n\n☑ Pack tent and sleeping bags\n☐ Groceries — meat, veggies\n☐ Charge power bank\n\n• If it rains, go indoor site\n• Car wash on the way back',
    bg: q == 'demo' ? '' : 'lined|${0xFFFBF7EC}',
    rich: ko
        ? [[29, {}], [13, {'c': 0xFFE5484D, 'b': 1}], [16, {}], [13, {'hl': 0xFFFFF27A}]]
        : [[53, {}], [25, {'c': 0xFFE5484D, 'b': 1}], [24, {}], [27, {'hl': 0xFFFFF27A}]],
    stk: [
      {'e': '🌲', 'x': 0.82, 'y': 30.0, 's': 1.2},
      {'e': '⛺', 'x': 0.7, 'y': 250.0, 's': 1.0},
    ],
  );
  openNote(context, m, tool: q == 'demo' ? '' : q);
}

/// 스티커 묶음 — 그림 라이브러리가 생기기 전까지는 휴대폰 그림 글자(이모지)로. 어느 나라에서나 보임
const _stickerSets = <(String, List<String>)>[
  ('기분', ['😀', '🥰', '😎', '😴', '😭', '😡', '🤔', '🥳', '😋', '🤗', '😇', '🙌']),
  ('자연', ['🌸', '🌷', '🌼', '🍀', '🌈', '☀️', '🌙', '⭐', '☁️', '❄️', '🌊', '🍂']),
  ('음식', ['☕', '🍰', '🍓', '🍕', '🍜', '🍎', '🧁', '🍩', '🍔', '🍙', '🥗', '🍺']),
  ('생활', ['📌', '📚', '✏️', '💡', '🎁', '🎈', '🛒', '💼', '🏠', '✈️', '🚗', '💰']),
  ('하트', ['❤️', '🧡', '💛', '💚', '💙', '💜', '🤍', '💖', '💕', '💯', '✨', '🎉']),
];

// 배경: 무늬 + 색 (저장은 「무늬|색값」)
const _bgKinds = ['plain', 'lined', 'wide', 'grid', 'dot'];
const _bgColors = <int>[0xFFFFFFFF, 0xFFFBF7EC, 0xFFFFF6DA, 0xFFFDEFF2, 0xFFEEF8F1, 0xFFF0F5FC, 0xFFEFEAFB, 0xFFF4F5F7];

class _Stk {
  String e;
  double x, y, s; // x 는 폭에 대한 비율(0~1), y 는 점
  _Stk(this.e, this.x, this.y, [this.s = 1]);
  Map<String, dynamic> toJson() => {'e': e, 'x': x, 'y': y, 's': s};
  static _Stk from(Map j) => _Stk('${j['e']}', (j['x'] as num).toDouble(), (j['y'] as num).toDouble(), (j['s'] as num? ?? 1).toDouble());
}

class NotePage extends StatefulWidget {
  final Memo m;
  final String tool;
  const NotePage(this.m, {super.key, this.tool = ''});
  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  Memo get m => widget.m;
  late final _title = TextEditingController(text: m.name);
  late final _body = RichCtl(text: m.text, runs: m.rich);
  bool _todoHintOff = false; // 「할 일로도 보낼까요?」 한 줄을 닫았거나 보냄 (대표님 12-13 밤)
  double _kbH = 290; // 키보드 높이 — 도구 판을 그 자리에 같은 높이로
  final _undo = UndoHistoryController();
  final _bodyFocus = FocusNode();
  final _titleFocus = FocusNode();
  bool get _typing => _bodyFocus.hasFocus || _titleFocus.hasFocus;
  final _scroll = ScrollController();
  late final _stks = [for (final j in m.stk) _Stk.from(j)];
  int? _selStk;
  late String _tool = const ['more', 'share', 'plan'].contains(widget.tool) ? '' : widget.tool; // text · bg · sticker · list
  int _set = 0; // 스티커 묶음
  bool _hear = false;
  String _prev = '';

  String get _kind => m.bg.contains('|') ? m.bg.split('|').first : 'plain';
  Color get _bgColor {
    if (!m.bg.contains('|')) return kPaper;
    final v = int.tryParse(m.bg.split('|').last);
    return v == null ? kPaper : Color(v);
  }

  @override
  void initState() {
    super.initState();
    _prev = _body.text;
    // 적는 중이면 도구 막대를 자판에 딱 붙임 (크롬처럼 자판 높이를 안 알려 주는 곳에서도)
    _bodyFocus.addListener(() => setState(() {}));
    _titleFocus.addListener(() => setState(() {}));
    _body.addListener(_listContinue);
    if (widget.tool == 'more') WidgetsBinding.instance.addPostFrameCallback((_) {
      _tool = '';
      _more();
    });
    if (widget.tool == 'share') WidgetsBinding.instance.addPostFrameCallback((_) {
      _tool = '';
      _share();
    });
    if (widget.tool == 'plan') WidgetsBinding.instance.addPostFrameCallback((_) {
      _tool = '';
      _toPlan();
    });
    if (m.text.isEmpty && m.name.isEmpty && widget.tool.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _bodyFocus.requestFocus());
  }

  @override
  void dispose() {
    if (_hear) Voice.stop();
    _title.dispose();
    _body.dispose();
    _undo.dispose();
    _bodyFocus.dispose();
    _titleFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ── 저장 ──
  /// 적은 날짜·시각 바꾸기 (달력 → 시각)
  Future<void> _editTime() async {
    final t = m.time;
    final d = await showDatePicker(context: context, initialDate: t, firstDate: DateTime(2000), lastDate: DateTime(2100), helpText: tr('날짜 바꾸기'));
    if (d == null || !mounted) return;
    final h = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(t), helpText: tr('시각 바꾸기'));
    if (!mounted) return;
    final n = DateTime(d.year, d.month, d.day, h?.hour ?? t.hour, h?.minute ?? t.minute);
    setState(() => m.at = n.millisecondsSinceEpoch);
    _save();
  }

  bool get _blank => _title.text.trim().isEmpty && _body.text.trim().isEmpty && m.atts.isEmpty && _stks.isEmpty;

  void _save() {
    if (!store.memos.contains(m)) return; // 다른 곳으로 보냈거나 지움
    if (_blank) {
      store.removeMemo(m);
      return;
    }
    m.name = _title.text.trim();
    final t = _body.text.trimRight();
    if (t.length != _body.text.length) _body.text = t;
    m.text = t;
    m.rich = _body.runs;
    m.stk = [for (final s in _stks) s.toJson()];
    store.changed();
  }

  // ── 목록: 줄 앞 표시(☐ · • · 1.) — 줄을 바꾸면 이어서 붙고, 빈 표시에서 또 바꾸면 끝남 ──
  // 들여쓰기는 줄 앞 전각 빈칸(　) 한 칸 = 한 단계 (대표님 12-13: 참고 앱처럼 ✓·★ 목록과 들여쓰기·내어쓰기)
  static const _ind = '　';
  static final _mark = RegExp(r'^(　*)(☐ |☑ |• |- |✓ |★ |(\d+)\. )');

  void _listContinue() {
    final t = _body.text, old = _prev;
    _prev = t;
    final sel = _body.selection;
    if (!sel.isCollapsed || t.length != old.length + 1 || sel.baseOffset < 1 || t[sel.baseOffset - 1] != '\n') return;
    final at = sel.baseOffset - 1; // 방금 넣은 줄바꿈 자리
    final ls = t.lastIndexOf('\n', at - 1) + 1;
    final line = t.substring(ls, at);
    final mk = _mark.firstMatch(line);
    if (mk == null) return;
    if (line.replaceAll(_ind, '').trim() == mk.group(2)!.trim()) {
      // 표시만 있는 줄에서 줄바꿈 → 목록 끝내기
      final nt = t.substring(0, ls) + t.substring(at + 1);
      _setBody(nt, ls);
      return;
    }
    var next = mk.group(2)!;
    if (next == '☑ ') next = '☐ ';
    final n = int.tryParse(mk.group(3) ?? '');
    if (n != null) next = '${n + 1}. ';
    next = mk.group(1)! + next;
    final nt = t.substring(0, at + 1) + next + t.substring(at + 1);
    _setBody(nt, at + 1 + next.length);
  }

  void _setBody(String t, int caret) {
    _prev = t;
    _body.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: caret));
  }

  /// 지금 줄 앞에 표시를 붙이거나 바꿈 (같은 표시면 뗌)
  void _toggleMark(String kind) {
    final t = _body.text;
    var c = _body.selection.baseOffset;
    if (c < 0) c = t.length;
    final ls = c == 0 ? 0 : t.lastIndexOf('\n', c - 1) + 1;
    final le = t.indexOf('\n', ls) < 0 ? t.length : t.indexOf('\n', ls);
    final line = t.substring(ls, le);
    // 들여쓰기 · 내어쓰기
    if (kind == 'in' || kind == 'out') {
      final lead = RegExp('^$_ind*').firstMatch(line)!.group(0)!.length;
      final nl = kind == 'in' ? (lead >= 4 ? line : _ind + line) : (lead == 0 ? line : line.substring(1));
      final caret = (c + nl.length - line.length).clamp(ls, ls + nl.length);
      _setBody(t.substring(0, ls) + nl + t.substring(le), caret);
      _bodyFocus.requestFocus();
      return;
    }
    final mk = _mark.firstMatch(line);
    final indent = mk?.group(1) ?? RegExp('^$_ind*').firstMatch(line)!.group(0)!;
    final cur = mk?.group(2) ?? '';
    final rest = line.substring(indent.length + cur.length);
    String want = switch (kind) { 'check' => '☐ ', 'dot' => '• ', 'dash' => '- ', 'tick' => '✓ ', 'star' => '★ ', _ => '1. ' };
    if (kind == 'num') {
      // 바로 윗줄이 번호면 이어서
      if (ls > 0) {
        final ps = t.lastIndexOf('\n', ls - 2) + 1;
        final pm = _mark.firstMatch(t.substring(ps, ls - 1));
        final pn = int.tryParse(pm?.group(3) ?? '');
        if (pn != null) want = '${pn + 1}. ';
      }
    }
    final same = (kind == 'check' && (cur == '☐ ' || cur == '☑ ')) || (kind == 'dot' && cur == '• ') || (kind == 'dash' && cur == '- ') || (kind == 'tick' && cur == '✓ ') || (kind == 'star' && cur == '★ ') || (kind == 'num' && mk?.group(3) != null);
    final nl = indent + (same ? rest : want + rest);
    _setBody(t.substring(0, ls) + nl + t.substring(le), ls + nl.length);
    _bodyFocus.requestFocus();
  }

  /// 체크 칸(☐)을 누르면 ☑ 로
  void _tapBody() {
    final t = _body.text;
    final c = _body.selection.baseOffset;
    if (c < 0 || t.isEmpty) return;
    var ls = c == 0 ? 0 : t.lastIndexOf('\n', c - 1) + 1;
    while (ls < t.length && t[ls] == _ind) {
      ls++; // 들여쓴 줄은 빈칸 뒤의 칸
    }
    if (c - ls > 1 || c < ls) return; // 줄 맨 앞(칸)을 누른 때만
    if (t.startsWith('☐ ', ls) || t.startsWith('☑ ', ls)) {
      final on = t.startsWith('☐ ', ls);
      final nt = t.substring(0, ls) + (on ? '☑ ' : '☐ ') + t.substring(ls + 2);
      _setBody(nt, math.min(nt.length, ls + 2));
    }
  }

  // ── 붙이기 ──
  Future<void> _addPhoto() async {
    if (m.atts.length >= kMaxAtts) {
      toast(context, tr('메모 하나에 {0}장까지 붙일 수 있어요', [kMaxAtts]));
      return;
    }
    final b = await pickPhoto(context);
    if (b == null) return;
    final id = await putAtt(b, 'p');
    if (!mounted || id == null) return;
    setState(() => m.atts.add(id));
    _save();
  }

  Future<void> _addDraw() async {
    if (m.atts.length >= kMaxAtts) {
      toast(context, tr('메모 하나에 {0}장까지 붙일 수 있어요', [kMaxAtts]));
      return;
    }
    final id = await newDrawAtt(context);
    if (!mounted || id == null) return;
    setState(() => m.atts.add(id));
    _save();
  }

  Future<void> _openAtt(String a) async {
    if (!a.startsWith('d')) return viewAtt(context, a);
    final n = await editDrawAtt(context, a);
    if (n == null || !mounted) return;
    setState(() {
      final i = m.atts.indexOf(a);
      if (i >= 0) m.atts[i] = n;
    });
    _save();
  }

  Future<void> _mic() async {
    if (_hear) {
      await Voice.stop();
      if (mounted) setState(() => _hear = false);
      return;
    }
    final before = _body.text.trimRight();
    setState(() => _hear = true);
    final ok = await Voice.start(
      onWords: (w) {
        if (!mounted) return;
        final t = before.isEmpty ? w : '$before $w';
        _setBody(t, t.length);
      },
      onStop: () {
        if (mounted && _hear) setState(() => _hear = false);
      },
    );
    if (!ok && mounted) {
      setState(() => _hear = false);
      toast(context, tr('이 기기에서는 말로 적기를 쓸 수 없어요'));
    }
  }

  void _addSticker(String e) {
    final y = _scroll.hasClients ? _scroll.offset + 140 : 140.0;
    setState(() {
      _stks.add(_Stk(e, 0.55 + (_stks.length % 3) * 0.08, y + (_stks.length % 4) * 14));
      _selStk = _stks.length - 1;
    });
  }

  // ── 보내기 · 잇기 (대표님 12-12: 글이 기본, 보내기로 일정·할 일·일기·보관함에 이어 쓰기) ──
  // 노트는 그대로 두고 그쪽에 한 벌 만든다 (옮기면 노트가 사라져 헷갈림)

  final _shotKey = GlobalKey();

  String get _head => _title.text.trim().isNotEmpty ? _title.text.trim() : firstLine(_body.text);
  String get _all {
    final head = _title.text.trim(), body = _body.text.trim();
    return [if (head.isNotEmpty) head, if (body.isNotEmpty) body].join('\n\n');
  }

  bool _hasText() {
    if (_all.isNotEmpty) return true;
    toast(context, tr('보낼 글이 없어요. 글을 먼저 적어 주세요'));
    return false;
  }

  /// 노트 한 장을 그림으로 (글·스티커·배경까지)
  Future<Uint8List?> _png() async {
    setState(() => _selStk = null);
    await Future.delayed(const Duration(milliseconds: 60));
    final ro = _shotKey.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return null;
    final img = await ro.toImage(pixelRatio: 2.5);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    return bd?.buffer.asUint8List();
  }

  Future<void> _share() async {
    final how = await _pickSheet(tr('보내기'), [
      (Icons.image_outlined, tr('그림으로'), tr('꾸민 모양 그대로 한 장'), 'img'),
      (Icons.notes_rounded, tr('글로'), tr('글자만 — 카톡·문자에 붙여 넣기 좋게'), 'txt'),
      (Icons.download_rounded, tr('사진첩에 저장'), tr('꾸민 모양 그대로 휴대폰 사진첩에'), 'save'),
    ]);
    if (how == null || !mounted) return;
    if (how == 'txt') {
      if (_hasText()) Share.share(_all);
      return;
    }
    final b = await _png();
    if (b == null || !mounted) return;
    if (how == 'save') return savePic(context, b, _head.isEmpty ? tr('노트') : _head);
    final name = _head.isEmpty ? tr('노트') : _head.replaceAll(RegExp(r'[\\/:*?"<>|]'), '');
    await Share.shareXFiles([XFile.fromData(b, mimeType: 'image/png', name: '$name.png')]);
  }

  /// 아래에서 올라오는 고르기 창 (그림·제목·설명 한 줄)
  Future<String?> _pickSheet(String title, List<(IconData, String, String, String)> items) => showModalBottomSheet<String>(
        context: context,
        backgroundColor: kPaper,
        barrierColor: const Color(0x331B2437),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk))),
              for (final it in items)
                InkWell(
                  onTap: () => Navigator.pop(c, it.$4),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      Icon(it.$1, size: 24, color: kInk),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(it.$2, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: kInk)),
                          if (it.$3.isNotEmpty) Text(it.$3, style: TextStyle(fontSize: 12.5, color: kSub, height: 1.4)),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );

  Future<void> _more() async {
    final r = await showDialog<String>(
      context: context,
      barrierColor: const Color(0x141B2437),
      builder: (c) => Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(c).top + 50, right: 12),
          child: Material(
            color: kPaper,
            elevation: 0,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 264,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine, width: 1), boxShadow: [BoxShadow(color: gSkin.shadow.withValues(alpha: 0.14), blurRadius: 22)]),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    for (final t in [
                      (m.pin ? Icons.push_pin : Icons.push_pin_outlined, m.pin ? tr('고정됨') : tr('고정'), 'pin'),
                      (Icons.copy_rounded, tr('복사'), 'copy'),
                      (Icons.delete_outline_rounded, tr('지우기'), 'del'),
                    ])
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.pop(c, t.$3),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(children: [
                              Icon(t.$1, size: 23, color: t.$3 == 'del' ? kRed : (t.$3 == 'pin' && m.pin ? kBlue : kInk)),
                              const SizedBox(height: 5),
                              Text(t.$2, style: TextStyle(fontSize: 12.5, color: kInk)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                ),
                Divider(height: 1, thickness: 1, color: kLine),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    for (final t in [
                      (Icons.event_outlined, tr('일정에 넣기'), 'plan'),
                      (Icons.check_box_outlined, tr('할 일에 넣기'), 'todo'),
                      if (store.uses('diary')) (Icons.menu_book_outlined, tr('오늘 일기에 붙이기'), 'diary'),
                      (Icons.folder_outlined, tr('보관함에 넣기'), 'keep'),
                      (Icons.download_rounded, tr('사진첩에 저장'), 'img'),
                    ])
                      InkWell(
                        onTap: () => Navigator.pop(c, t.$3),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          child: Row(children: [
                            Icon(t.$1, size: 22, color: kInk),
                            const SizedBox(width: 14),
                            Text(t.$2, style: TextStyle(fontSize: 15, color: kInk)),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    if (r == null || !mounted) return;
    switch (r) {
      case 'pin':
        setState(() => m.pin = !m.pin);
        _save();
      case 'copy':
        if (_hasText()) copyText(context, _all);
      case 'del':
        if (!await confirm(context, tr('이 노트를 휴지통으로 옮길까요?')) || !mounted) return;
        store.removeMemo(m); // 휴지통으로 (그림은 비울 때 지움)
        Navigator.pop(context);
      case 'plan':
        await _toPlan();
      case 'todo':
        _toTodo();
      case 'diary':
        _toDiary();
      case 'keep':
        await _toKeep();
      case 'img':
        final b = await _png();
        if (b == null || !mounted) return;
        await savePic(context, b, _head.isEmpty ? tr('노트') : _head);
    }
  }

  /// 일정에 넣기: 제목·날짜·시각을 정하는 창
  Future<void> _toPlan() async {
    if (!_hasText()) return;
    final t = TextEditingController(text: _head);
    var day = DateTime.now();
    TimeOfDay? at;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPaper,
      barrierColor: const Color(0x331B2437),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (c) => StatefulBuilder(builder: (c, set) {
        Widget line(IconData i, String l, String v, VoidCallback tap) => InkWell(
              onTap: tap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
                child: Row(children: [
                  Icon(i, size: 22, color: kInk),
                  const SizedBox(width: 12),
                  Text(l, style: TextStyle(fontSize: 15, color: kInk)),
                  const Spacer(),
                  Text(v, style: TextStyle(fontSize: 15, color: kBlue, fontWeight: FontWeight.w600)),
                  Icon(Icons.chevron_right_rounded, size: 20, color: kMute),
                ]),
              ),
            );
        final now = DateTime.now();
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(c).bottom + MediaQuery.paddingOf(c).bottom + 14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              IconButton(onPressed: () => Navigator.pop(c), icon: Icon(Icons.close_rounded, color: kInk)),
              Expanded(child: Text(tr('일정에 넣기'), textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk))),
              IconButton(onPressed: () => Navigator.pop(c, true), icon: Icon(Icons.check_rounded, color: kBlue)),
            ]),
            const SizedBox(height: 6),
            Field(controller: t, maxLines: 1, hint: tr('제목')),
            const SizedBox(height: 6),
            line(Icons.calendar_today_outlined, tr('날짜'), '${dayLabel(day, now)} ${day.month}.${day.day}', () async {
              final d = await showDatePicker(context: c, initialDate: day, firstDate: DateTime(now.year - 2), lastDate: DateTime(now.year + 5));
              if (d != null) set(() => day = d);
            }),
            Divider(height: 1, thickness: 1, color: kLine),
            line(Icons.schedule_rounded, tr('시각'), at == null ? tr('없음') : '${two(at!.hour)}:${two(at!.minute)}', () async {
              final x = await showTimePicker(context: c, initialTime: at ?? const TimeOfDay(hour: 9, minute: 0));
              if (x != null) set(() => at = x);
            }),
            const SizedBox(height: 14),
            InkBtn(tr('일정에 넣기'), onTap: () => Navigator.pop(c, true)),
          ]),
        );
      }),
    );
    final title = t.text.trim();
    t.dispose();
    if (ok != true || !mounted) return;
    store.addPlan(title.isEmpty ? _head : title, ymd(day), at == null ? '' : '${two(at!.hour)}:${two(at!.minute)}');
    toast(context, tr('{0}월 {1}일 일정에 넣었어요', [day.month, day.day]));
  }

  /// 할 일에 넣기: 체크 목록(☐)이 있으면 한 줄씩 모두, 없으면 제목 한 줄
  /// 노트 안 체크 줄(☐)이 둘 넘으면 「할 일로도 보낼까요?」 한 줄 — 체크리스트(노트 안)와 할 일(따로 목록)의 차이를 자연스럽게 알림
  Widget _todoHint() => ListenableBuilder(
        listenable: _body,
        builder: (context, _) {
          if (_todoHintOff) return const SizedBox.shrink();
          final n = _body.text.split('\n').where((l0) {
            final l = l0.replaceAll(_ind, '');
            return l.startsWith('☐ ') && l.substring(2).trim().isNotEmpty;
          }).length;
          if (n < 2) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.fromLTRB(kPad, 0, kPadR, 6),
            padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
            decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Expanded(child: Text(tr('체크 줄 {0}개 · 할 일 목록에도 넣을까요?', [n]), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: kSub))),
              GestureDetector(
                onTap: () {
                  _toTodo();
                  setState(() => _todoHintOff = true);
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: Text(tr('넣기'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk))),
              ),
              GestureDetector(
                onTap: () => setState(() => _todoHintOff = true),
                behavior: HitTestBehavior.opaque,
                child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.close_rounded, size: 15, color: kMute)),
              ),
            ]),
          );
        },
      );

  void _toTodo() {
    if (!_hasText()) return;
    final items = [
      for (final l0 in _body.text.split('\n'))
        if (l0.replaceAll(_ind, '') case final l when l.startsWith('☐ ') && l.substring(2).trim().isNotEmpty) l.substring(2).trim(),
    ];
    if (items.isEmpty) items.add(_head);
    for (final i in items) {
      store.addTodo(i);
    }
    toast(context, items.length > 1 ? tr('할 일 {0}개를 넣었어요', [items.length]) : tr('할 일에 넣었어요'));
  }

  /// 오늘 일기에 붙이기 (오늘 일기가 있으면 아래에 이어서)
  void _toDiary() {
    if (!_hasText()) return;
    final today = ymd(DateTime.now());
    final d = store.diaryOn(today);
    if (d == null) {
      store.putDiary(Diary(id: store.newId(), day: today, text: _all, at: DateTime.now().millisecondsSinceEpoch));
    } else {
      d.text = d.text.trim().isEmpty ? _all : '${d.text.trimRight()}\n\n$_all';
      store.putDiary(d);
    }
    toast(context, tr('오늘 일기에 붙였어요'));
  }

  Future<void> _toKeep() async {
    if (!_hasText()) return;
    if (store.shelves.isEmpty) store.addShelf(tr('자주 꺼내 보는 것'));
    final id = await _pickSheet(tr('어느 분류에 보관할까요?'), [for (final s in store.shelves) (Icons.folder_outlined, s.name, '', s.id)]);
    if (id == null || !mounted) return;
    final s = store.shelves.firstWhere((e) => e.id == id);
    final body = _title.text.trim().isNotEmpty ? _body.text.trim() : restLines(_body.text);
    store.addKeep(s, _head, body);
    toast(context, tr('「{0}」에 보관했어요', [s.name]));
  }

  void _pickTool(String t) {
    setState(() {
      _tool = _tool == t ? '' : t;
      _selStk = null;
    });
    if (_tool == 'bg' || _tool == 'sticker' || _tool == 'text') SystemChannels.textInput.invokeMethod('TextInput.hide');
  }

  // ── 그리기 ──
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    if (kb > 150) _kbH = kb - MediaQuery.paddingOf(context).bottom;
    final base = TextStyle(fontSize: 16.5, height: 1.65, color: kInk, letterSpacing: -0.2);
    return PopScope(
      onPopInvokedWithResult: (_, __) => _save(),
      child: Scaffold(
        backgroundColor: _bgColor,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            // 위 막대
            SizedBox(
              height: 54,
              child: Row(children: [
                IconButton(onPressed: () => Navigator.maybePop(context), icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: kInk)),
                const Spacer(),
                ValueListenableBuilder<UndoHistoryValue>(
                  valueListenable: _undo,
                  builder: (c, v, _) => Row(children: [
                    IconButton(onPressed: v.canUndo ? _undo.undo : null, icon: Icon(Icons.undo_rounded, size: 22, color: v.canUndo ? kInk : kMute)),
                    IconButton(onPressed: v.canRedo ? _undo.redo : null, icon: Icon(Icons.redo_rounded, size: 22, color: v.canRedo ? kInk : kMute)),
                  ]),
                ),
                const Spacer(),
                IconButton(onPressed: _toPlan, icon: Icon(Icons.event_outlined, size: 22, color: kInk), tooltip: tr('일정에 넣기')),
                IconButton(onPressed: _share, icon: Icon(Icons.ios_share_rounded, size: 21, color: kInk), tooltip: tr('보내기')),
                IconButton(onPressed: _more, icon: Icon(Icons.more_vert_rounded, size: 22, color: kInk)),
                const SizedBox(width: 4),
              ]),
            ),
            // 종이
            Expanded(
              child: LayoutBuilder(builder: (c, box) {
                final w = box.maxWidth;
                return Stack(children: [
                  Positioned.fill(child: ColoredBox(color: _bgColor)),
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => setState(() => _selStk = null),
                    child: SingleChildScrollView(
                      controller: _scroll,
                      padding: EdgeInsets.zero,
                      child: RepaintBoundary(
                        key: _shotKey,
                        // 배경 무늬는 글 종이 안에 깔아 글과 함께 움직임 (대표님 12-13: 바깥 여백에만 깔렸음)
                        child: _NotePaper(
                        kind: _kind,
                        color: _bgColor,
                        minH: box.maxHeight,
                        child: Stack(clipBehavior: Clip.none, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            // 날짜·시각 — 연필을 누르면 바꿈 (대표님 12-13)
                            GestureDetector(
                              onTap: _editTime,
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Text('${dayLabel(m.time, now)} ${m.time.month}.${m.time.day} ${hm(m.time)}', style: TextStyle(fontSize: 13, color: kSub, fontWeight: FontWeight.w400)),
                                  const SizedBox(width: 5),
                                  Icon(Icons.edit_outlined, size: 14, color: kSub),
                                ]),
                              ),
                            ),
                            const Spacer(),
                            if (m.pin) Icon(Icons.push_pin, size: 16, color: kBlue),
                          ]),
                          TextField(
                            controller: _title,
                            focusNode: _titleFocus,
                            onTap: () {
                              if (_tool != '' && _tool != 'list') setState(() => _tool = '');
                            },
                            maxLines: null,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => _bodyFocus.requestFocus(),
                            style: decoStyle(TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.6, height: 1.35), m.font, m.ink),
                            decoration: InputDecoration(hintText: tr('제목'), hintStyle: TextStyle(color: kMute, fontWeight: FontWeight.w600), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.only(top: 10, bottom: 6)),
                          ),
                          TextField(
                            controller: _body,
                            focusNode: _bodyFocus,
                            undoController: _undo,
                            maxLines: null,
                            minLines: 8,
                            keyboardType: TextInputType.multiline,
                            onTap: () {
                              if (_tool != '' && _tool != 'list') setState(() => _tool = '');
                              _tapBody();
                            },
                            style: decoStyle(base, m.font, m.ink),
                            decoration: InputDecoration(hintText: tr('내용'), hintStyle: TextStyle(color: kMute), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 4)),
                          ),
                          if (m.atts.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(spacing: 10, runSpacing: 10, children: [
                              for (final a in m.atts)
                                Stack(clipBehavior: Clip.none, children: [
                                  GestureDetector(
                                    onTap: () => _openAtt(a),
                                    child: Container(
                                      width: a.startsWith('d') ? w - kPad - kPadR : 120,
                                      height: a.startsWith('d') ? (w - kPad - kPadR) * 1.0 : 120,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: kLine, width: 1)),
                                      child: AttImage(a, fit: a.startsWith('d') ? BoxFit.contain : BoxFit.cover),
                                    ),
                                  ),
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: GestureDetector(
                                      onTap: () async {
                                        if (!await confirm(context, tr('이 그림을 뺄까요?'), yes: tr('빼기'))) return;
                                        setState(() => m.atts.remove(a));
                                        dropAtt(a);
                                        _save();
                                      },
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(color: Color(0xB31B2437), shape: BoxShape.circle),
                                        child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFFFFFFFF)),
                                      ),
                                    ),
                                  ),
                                ]),
                            ]),
                          ],
                        ]),
                        // 스티커 (글 위에 얹힘, 끌어서 옮기고 두 손가락으로 크기)
                        for (var i = 0; i < _stks.length; i++) _stickerView(i, w - kPad - kPadR),
                      ]),
                        ),
                      ),
                    ),
                  ),
                ]);
              }),
            ),
            if (_tool == 'list') _listRow(),
            _todoHint(),
            _toolbar(kb, panel: _panelOn(kb)),
            if (_panelOn(kb)) SizedBox(height: _kbH + MediaQuery.paddingOf(context).bottom, child: _toolPanel()),
          ]),
        ),
      ),
    );
  }

  Widget _stickerView(int i, double w) {
    final s = _stks[i];
    final on = _selStk == i;
    final size = 54.0 * s.s;
    double s0 = s.s;
    return Positioned(
      left: s.x * w - size / 2,
      top: s.y - size / 2,
      child: GestureDetector(
        onTap: () => setState(() => _selStk = on ? null : i),
        onScaleStart: (_) {
          s0 = s.s;
          setState(() => _selStk = i);
        },
        onScaleUpdate: (d) => setState(() {
          s.x = ((s.x * w + d.focalPointDelta.dx) / w).clamp(0.0, 1.0).toDouble();
          s.y = math.max(0, s.y + d.focalPointDelta.dy);
          if (d.pointerCount > 1) s.s = (s0 * d.scale).clamp(0.4, 4.0).toDouble();
        }),
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: on ? BoxDecoration(border: Border.all(color: const Color(0xCC2F6FDE), width: 1), borderRadius: BorderRadius.circular(8)) : null,
            child: Text(s.e, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: size * 0.78, height: 1)),
          ),
          if (on) ...[
            Positioned(
              top: -12,
              left: -12,
              child: GestureDetector(
                onTap: () => setState(() {
                  _stks.removeAt(i);
                  _selStk = null;
                }),
                child: _knob(Icons.close_rounded),
              ),
            ),
            Positioned(
              bottom: -12,
              right: -12,
              child: GestureDetector(
                onPanUpdate: (d) => setState(() => s.s = (s.s + (d.delta.dx + d.delta.dy) / 80).clamp(0.4, 4.0).toDouble()),
                child: _knob(Icons.open_in_full_rounded),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _knob(IconData i) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(color: const Color(0xFFFFFFFF), shape: BoxShape.circle, border: Border.all(color: const Color(0x332F6FDE), width: 1), boxShadow: const [BoxShadow(color: Color(0x1A1B2437), blurRadius: 6)]),
        child: Icon(i, size: 14, color: const Color(0xFF2F6FDE)),
      );

  // ── 아래 도구 ──
  bool _panelOn(double kb) => _tool != '' && _tool != 'list' && kb < 80;

  Widget _toolbar(double kb, {bool panel = false}) {
    Widget b(IconData i, String tip, VoidCallback on, {bool active = false, Color? color}) => Expanded(
          child: Tooltip(
            message: tip,
            child: GestureDetector(
              onTap: on,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: active ? kBlue.withValues(alpha: 0.12) : null, borderRadius: BorderRadius.circular(12)),
                child: Icon(i, size: 24, color: color ?? (active ? kBlue : kInk)),
              ),
            ),
          ),
        );
    return Container(
      margin: EdgeInsets.fromLTRB(10, 4, 10, (kb > 0 || panel || _typing ? 4 : MediaQuery.paddingOf(context).bottom + 8)),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine, width: 1), boxShadow: kShadow),
      child: Row(children: [
        b(Icons.text_fields_rounded, tr('글꼴·색'), () => _pickTool('text'), active: _tool == 'text'),
        b(Icons.format_paint_outlined, tr('배경'), () => _pickTool('bg'), active: _tool == 'bg'),
        b(Icons.emoji_emotions_outlined, tr('스티커'), () => _pickTool('sticker'), active: _tool == 'sticker'),
        b(Icons.checklist_rounded, tr('목록'), () => _pickTool('list'), active: _tool == 'list'),
        b(Icons.add_photo_alternate_outlined, tr('사진'), _addPhoto),
        b(Icons.draw_outlined, tr('그리기'), _addDraw),
        b(_hear ? Icons.mic_rounded : Icons.mic_none_rounded, tr('말로 적기'), _mic, active: _hear, color: _hear ? kRed : null),
      ]),
    );
  }

  Widget _listRow() {
    Widget b(IconData i, String tip, String kind) => Expanded(
          child: GestureDetector(
            onTap: () => _toggleMark(kind),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(height: 42, child: Tooltip(message: tip, child: Icon(i, size: 23, color: kInk))),
          ),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine, width: 1)),
      child: Row(children: [
        b(Icons.check_box_outlined, tr('체크 목록'), 'check'),
        b(Icons.format_list_bulleted_rounded, tr('점 목록'), 'dot'),
        b(Icons.checklist_rtl_rounded, tr('✓ 목록'), 'tick'),
        b(Icons.horizontal_rule_rounded, tr('줄표 목록'), 'dash'),
        b(Icons.format_list_numbered_rounded, tr('번호 목록'), 'num'),
        b(Icons.star_border_rounded, tr('별 목록'), 'star'),
        Container(width: 1, height: 22, color: kLine),
        b(Icons.format_indent_increase_rounded, tr('들여쓰기'), 'in'),
        b(Icons.format_indent_decrease_rounded, tr('내어쓰기'), 'out'),
      ]),
    );
  }

  Widget _toolPanel() {
    Widget body;
    switch (_tool) {
      case 'text':
        body = _stylePanel();
      case 'bg':
        body = Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 74,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final k in _bgKinds)
                  GestureDetector(
                    onTap: () {
                      setState(() => m.bg = '$k|${_bgColor.toARGB32()}');
                      _save();
                    },
                    child: Container(
                      width: 52,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: _kind == k ? kBlue : kLine, width: 1)),
                      clipBehavior: Clip.antiAlias,
                      child: CustomPaint(painter: _BgPainter(k, _bgColor, null, small: true)),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final v in _bgColors)
                GestureDetector(
                  onTap: () {
                    setState(() => m.bg = '$_kind|$v');
                    _save();
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _bgColor.toARGB32() == v ? kInk : const Color(0x00000000), width: 1)),
                    child: Container(decoration: BoxDecoration(color: Color(v), shape: BoxShape.circle, border: Border.all(color: const Color(0x261B2437), width: 1))),
                  ),
                ),
            ]),
          ]),
        );
      default: // sticker
        final set = _stickerSets[_set];
        body = Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: [
              for (var i = 0; i < _stickerSets.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _set = i),
                  child: Container(
                    margin: const EdgeInsets.only(right: 4, top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _set == i ? kBlue.withValues(alpha: 0.12) : null, borderRadius: BorderRadius.circular(14)),
                    child: Text('${_stickerSets[i].$2.first} ${tr(_stickerSets[i].$1)}', style: TextStyle(fontSize: 13, color: _set == i ? kBlue : kSub, fontWeight: _set == i ? FontWeight.w700 : FontWeight.w400)),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: LayoutBuilder(builder: (c, box) {
              // 넓은 화면(접는 폰·태블릿)에서 그림이 커져 아래가 잘리지 않게: 칸은 64 안팎으로, 줄 수만 늘림
              final cols = (box.maxWidth / 64).floor().clamp(6, 14);
              final d = box.maxWidth / cols;
              return Wrap(children: [
                for (final e in set.$2)
                  GestureDetector(
                    onTap: () => _addSticker(e),
                    child: SizedBox(width: d, height: d * 0.9, child: Center(child: Text(e, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: d * 0.5)))),
                  ),
              ]);
            }),
          ),
        ]);
    }
    return Container(
      decoration: BoxDecoration(color: kField, border: Border(top: BorderSide(color: kLine, width: 1))),
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: SingleChildScrollView(child: body),
    );
  }

  // ── 글자 모양 판: 고른 글자에 바로, 안 고르면 이제 적을 글자에 ──
  static const _txtColors = [0xFFE5484D, 0xFFEF7A1A, 0xFFD9A300, 0xFF2E9E5B, 0xFF2F6FDE, 0xFF7C4DDB, 0xFF2B3A67, 0xFF7A8290];
  static const _hlColors = [0xFFFFF27A, 0xFFDDF59A, 0xFFBFE4FF, 0xFFC4F0DC, 0xFFFFD9B3, 0xFFFFD0E2, 0xFFE3D7FF];

  /// 판을 닫고 바로 자판 (「쓰기」 단추)
  void _writeNow() {
    setState(() => _tool = '');
    _bodyFocus.requestFocus();
    SystemChannels.textInput.invokeMethod('TextInput.show');
  }

  /// 모양을 고르면 판을 닫고 바로 자판을 띄움 — 고른 모양으로 이어서 적게 (대표님 12-13: 동선이 두 번 움직임)
  /// 크기 −/+ 와 굵게·기울임·밑줄·취소선은 겹쳐 쓰는 것이라 판을 그대로 둠 (keep) — 다 고르면 「쓰기」
  void _style(Sty Function(Sty) f, {bool keep = false}) {
    setState(() {
      _body.restyle(f);
      if (!keep) _tool = '';
    });
    if (keep) return;
    _bodyFocus.requestFocus();
    SystemChannels.textInput.invokeMethod('TextInput.show');
  }

  Widget _stylePanel() {
    final h = _body.here;
    Widget chip(String t, bool on, VoidCallback tap, {double w = 0, TextStyle? ts}) => GestureDetector(
          onTap: tap,
          child: Container(
            height: 38,
            constraints: BoxConstraints(minWidth: w),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? kBlue.withValues(alpha: 0.1) : kPaper, borderRadius: BorderRadius.circular(10), border: Border.all(color: on ? kBlue : kLine, width: 1)),
            child: Text(t, textScaler: TextScaler.noScaling, style: (ts ?? const TextStyle()).copyWith(fontSize: ts?.fontSize ?? 14, color: on ? kBlue : kInk)),
          ),
        );
    Widget dot(int v, bool on, VoidCallback tap, {bool hl = false}) => GestureDetector(
          onTap: tap,
          child: Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? kInk : const Color(0x00000000), width: 1)),
            child: Container(
              decoration: BoxDecoration(color: v == 0 ? kPaper : Color(v), shape: BoxShape.circle, border: Border.all(color: const Color(0x1F1B2437), width: 1)),
              child: v == 0 ? Icon(Icons.block_rounded, size: 16, color: kMute) : null,
            ),
          ),
        );
    Widget row(IconData lead, List<Widget> kids) => SizedBox(
          height: 40,
          child: Row(children: [
            SizedBox(width: 30, child: Icon(lead, size: 20, color: kSub)),
            Expanded(child: ListView(scrollDirection: Axis.horizontal, children: [for (final k in kids) Padding(padding: const EdgeInsets.only(right: 6), child: k)])),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          chip(tr('제목1'), h.lv == 1, () => _style((s) => s.copy(lv: s.lv == 1 ? 0 : 1, fs: 0)), ts: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(width: 6),
          chip(tr('제목2'), h.lv == 2, () => _style((s) => s.copy(lv: s.lv == 2 ? 0 : 2, fs: 0)), ts: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 6),
          chip(tr('본문'), h.lv == 0, () => _style((s) => s.copy(lv: 0, fs: 0))),
          const Spacer(),
          // 크기
          Container(
            height: 38,
            decoration: BoxDecoration(color: kPaper, borderRadius: BorderRadius.circular(10), border: Border.all(color: kLine, width: 1)),
            child: Row(children: [
              IconButton(visualDensity: VisualDensity.compact, onPressed: () => _style((s) => s.copy(fs: (s.size - 1).clamp(10, 48).round()), keep: true), icon: Icon(Icons.remove_rounded, size: 18, color: kInk)),
              SizedBox(width: 26, child: Text('${h.size.round()}', textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 14, color: kInk, fontWeight: FontWeight.w600))),
              IconButton(visualDensity: VisualDensity.compact, onPressed: () => _style((s) => s.copy(fs: (s.size + 1).clamp(10, 48).round()), keep: true), icon: Icon(Icons.add_rounded, size: 18, color: kInk)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          chip('B', h.b, () => _style((s) => s.copy(b: !h.b), keep: true), w: 46, ts: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(width: 6),
          chip('I', h.i, () => _style((s) => s.copy(i: !h.i), keep: true), w: 46, ts: const TextStyle(fontStyle: FontStyle.italic, fontSize: 16)),
          const SizedBox(width: 6),
          chip('U', h.u, () => _style((s) => s.copy(u: !h.u), keep: true), w: 46, ts: const TextStyle(decoration: TextDecoration.underline, fontSize: 16)),
          const SizedBox(width: 6),
          chip('S', h.s, () => _style((s) => s.copy(s: !h.s), keep: true), w: 46, ts: const TextStyle(decoration: TextDecoration.lineThrough, fontSize: 16)),
          const Spacer(),
          // 여러 개 고른 뒤 바로 이어 쓰기 (대표님 12-13)
          GestureDetector(
            onTap: _writeNow,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_rounded, size: 18, color: kOnInk),
                const SizedBox(width: 4),
                Text(tr('쓰기'), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kOnInk)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        row(Icons.format_color_text_rounded, [
          dot(0, h.c == 0, () => _style((s) => s.copy(c: 0))),
          for (final v in _txtColors) dot(v, h.c == v, () => _style((s) => s.copy(c: v))),
        ]),
        const SizedBox(height: 6),
        row(Icons.border_color_outlined, [
          dot(0, h.hl == 0, () => _style((s) => s.copy(hl: 0))),
          for (final v in _hlColors) dot(v, h.hl == v, () => _style((s) => s.copy(hl: v))),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 58,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final p in kPens)
              GestureDetector(
                onTap: () => _style((s) => s.copy(f: p.$1)),
                child: Container(
                  width: 86,
                  margin: const EdgeInsets.only(right: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: h.f == p.$1 ? kBlue.withValues(alpha: 0.1) : kPaper, borderRadius: BorderRadius.circular(10), border: Border.all(color: h.f == p.$1 ? kBlue : kLine, width: 1)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(tr('가나다'), textScaler: TextScaler.noScaling, style: TextStyle(fontFamily: p.$3, fontSize: 17 * p.$4, height: 1.1, color: h.f == p.$1 ? kBlue : kInk)),
                    Text(tr(p.$2), textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 10, height: 1.3, color: kMute)),
                  ]),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// 노트 배경 무늬 (글과 함께 위아래로 흐름)
class _BgPainter extends CustomPainter {
  final String kind;
  final Color color;
  final ScrollController? scroll;
  final bool small;
  _BgPainter(this.kind, this.color, this.scroll, {this.small = false}) : super(repaint: scroll);
  @override
  void paint(Canvas c, Size size) {
    if (small) {
      c.scale(0.5);
      paintNotePaper(c, size * 2, kind, color);
      return;
    }
    final off = (scroll != null && scroll!.hasClients) ? scroll!.offset : 0.0;
    c.save();
    c.clipRect(Offset.zero & size);
    // 줄 간격(30)만큼 돌아가며 그려 무늬가 글과 같이 움직이게
    c.translate(0, -(off % 120));
    paintNotePaper(c, Size(size.width, size.height + 120), kind, color);
    c.restore();
  }

  @override
  bool shouldRepaint(_BgPainter o) => o.kind != kind || o.color != color;
}


/// 노트 종이: 배경 색 + 무늬를 화면 폭 끝까지 깔고, 그 안에 글을 여백 두고 놓음 (그림으로 보내기에도 그대로 찍힘)
class _NotePaper extends StatelessWidget {
  final String kind;
  final Color color;
  final double minH;
  final Widget child;
  const _NotePaper({required this.kind, required this.color, required this.minH, required this.child});
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: minH),
        child: CustomPaint(
          painter: _BgPainter(kind, color, null),
          child: Padding(padding: const EdgeInsets.fromLTRB(kPad, 6, kPadR, 120), child: child),
        ),
      );
}
