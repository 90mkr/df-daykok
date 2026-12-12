// 여러 화면이 같이 쓰는 부품
import 'l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'voice.dart';
import 'icons.dart';

/// 지금 글자 크기 배율 (왼쪽 시간 칸처럼 글자에 맞춰 넓어져야 하는 자리에 곱한다)
double fz(BuildContext c) => MediaQuery.textScalerOf(c).scale(1);

String _ka(String s) => s.replaceAllMapped(RegExp(r'\S+'), (m) => m[0]!.runes.map(String.fromCharCode).join('\u2060'));

void toast(BuildContext context, String msg) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(SnackBar(
    content: Text(msg, style: TextStyle(fontFamily: 'Pretendard', fontSize: 13.5, color: kOnInk)),
    duration: const Duration(milliseconds: 1600),
    margin: const EdgeInsets.fromLTRB(20, 0, 70, 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  ));
}

Future<void> copyText(BuildContext context, String text, [String? msg]) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) toast(context, msg ?? tr('복사했어요'));
}

Future<bool> confirm(BuildContext context, String msg, {String? yes}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 26, 24, 8),
      content: Text(msg, style: TextStyle(fontSize: 15, height: 1.4, color: kInk)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소'), style: TextStyle(color: kSub))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(yes ?? tr('지우기'), style: TextStyle(color: kRed, fontWeight: FontWeight.w700))),
      ],
    ),
  );
  return r == true;
}

/// 한 줄 글을 물어보는 작은 창 (분류 이름 등)
Future<String?> askText(BuildContext context, String title, {String init = '', String hint = ''}) {
  final c = TextEditingController(text: init);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: 14,
        style: TextStyle(fontSize: 15, color: kInk),
        decoration: InputDecoration(hintText: hint, hintStyle: TextStyle(color: kMute), counterText: ''),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('취소'), style: TextStyle(color: kSub))),
        TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(tr('확인'), style: TextStyle(color: kInk, fontWeight: FontWeight.w700))),
      ],
    ),
  );
}

/// 아래에서 올라오는 창 (자판이 올라오면 같이 올라감)
Future<T?> openSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPaper,
      barrierColor: const Color(0x551B2437),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: SafeArea(top: false, child: child),
      ),
    );

/// 창 안 기본 틀: 위 손잡이 + 제목 + 내용
class SheetBody extends StatelessWidget {
  final String title;
  final String? thin; // 제목 옆 가는 글
  final List<Widget> children;
  const SheetBody({super.key, required this.title, this.thin, required this.children});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: kLineDark, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text.rich(TextSpan(children: [
            TextSpan(text: title, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (thin != null) TextSpan(text: '  $thin', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 13, color: kSub)),
          ]), style: TextStyle(fontSize: 18, letterSpacing: -0.5, color: kInk)),
          const SizedBox(height: 14),
          ...children,
        ]),
      );
}

/// 창 안 글 칸. 여러 줄 적는 칸(내용·일기 등)에는 오른쪽 위에 마이크가 붙어 말로 적을 수 있다 (대표님 11-30: 이런 데도 마이크)
class Field extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final int minLines;
  final int? maxLines;
  final bool autofocus;
  final bool bold;
  final bool number; // 숫자 자판
  final TextStyle Function(TextStyle)? look; // 종이 안 꾸미기(글꼴·글자색)를 적는 칸에도 그대로 보여 줌
  const Field({super.key, required this.controller, this.hint = '', this.minLines = 1, this.maxLines = 1, this.autofocus = false, this.bold = false, this.number = false, this.look});
  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  bool _hear = false;
  String _before = '';

  bool get _voice => widget.maxLines != 1 && !widget.number;

  Future<void> _mic() async {
    final c = widget.controller;
    if (_hear) {
      await Voice.stop();
      if (mounted) setState(() => _hear = false);
      return;
    }
    _before = c.text.trimRight();
    setState(() => _hear = true);
    final ok = await Voice.start(
      onWords: (w) {
        if (!mounted) return;
        final t = _before.isEmpty ? w : '$_before $w';
        c.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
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

  @override
  void dispose() {
    if (_hear) Voice.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(12), border: Border.all(color: _hear ? kRed : kLineDark, width: 1)),
        padding: EdgeInsets.fromLTRB(14, 2, _voice ? 6 : 14, 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextField(
              controller: widget.controller,
              autofocus: widget.autofocus,
              minLines: widget.minLines,
              maxLines: widget.maxLines,
              keyboardType: widget.number ? const TextInputType.numberWithOptions(decimal: true) : (widget.maxLines == 1 ? TextInputType.text : TextInputType.multiline),
              style: (widget.look ?? (t) => t)(TextStyle(fontSize: 15, height: 1.45, color: kInk, fontWeight: widget.bold ? FontWeight.w700 : FontWeight.w400)),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                hintText: _hear ? tr('듣고 있어요… 말씀하세요') : widget.hint,
                hintStyle: TextStyle(color: _hear ? kRed : kMute, fontWeight: FontWeight.w400),
              ),
            ),
          ),
          if (_voice)
            Padding(
              padding: const EdgeInsets.only(top: 5, left: 4),
              child: GestureDetector(
                onTap: _mic,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _hear ? kRed : kField, borderRadius: BorderRadius.circular(6)),
                  child: _hear ? const Icon(Icons.stop_rounded, size: 22, color: Colors.white) : DkIcon('mic', size: 24, color: kSecInk),
                ),
              ),
            ),
        ]),
      );
}

/// 짙은 단추
class InkBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool line; // 선만 있는 단추
  final Color? color;
  const InkBtn(this.label, {super.key, required this.onTap, this.line = false, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? kInk;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(color: line ? kField : c, borderRadius: BorderRadius.circular(12), border: Border.all(color: line ? kLineDark : c, width: 1)),
        child: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: line ? c : kOnInk, letterSpacing: -0.2)),
      ),
    );
  }
}

/// 창 안 작은 동작 단추 (아이콘 + 글)
class Act extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool on;
  final Color? color;
  const Act(this.icon, this.label, {super.key, required this.onTap, this.on = false, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? (on ? kBlue : kInk);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(10), border: Border.all(color: on ? kBlue : kLineDark, width: 1)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: c),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c, letterSpacing: -0.2)),
        ]),
      ),
    );
  }
}

/// 화면 맨 위 「탁 적는」 칸
class QuickInput extends StatefulWidget {
  final String hint;
  final bool multi; // 여러 줄
  final ValueChanged<String> onSubmit;
  final Widget? extra; // 보내기 단추 왼쪽 (예: 시간 고르기)
  final bool voice; // 말로 적기 단추
  final bool bare; // 테두리 없이 (그림자만) — 메모 화면 (대표님 12-13)
  final Future<bool> Function(String)? onTry; // 있으면 이것을 부르고, true 일 때만 칸을 비움 (할 일: 날짜를 묻고 닫으면 글이 남게)
  const QuickInput({super.key, required this.hint, required this.onSubmit, this.multi = false, this.extra, this.voice = true, this.bare = false, this.onTry});
  @override
  State<QuickInput> createState() => _QuickInputState();
}

class _QuickInputState extends State<QuickInput> {
  final _c = TextEditingController();
  final _f = FocusNode();
  bool _hear = false; // 듣는 중
  String _before = ''; // 듣기 전 적혀 있던 글

  Future<void> _mic() async {
    if (_hear) {
      await Voice.stop();
      if (mounted) setState(() => _hear = false);
      return;
    }
    _before = _c.text.trim();
    setState(() => _hear = true);
    final ok = await Voice.start(
      onWords: (w) {
        if (!mounted) return;
        final t = _before.isEmpty ? w : '$_before $w';
        _c.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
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

  @override
  void initState() {
    super.initState();
    _f.addListener(() => setState(() {}));
    _c.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    if (_hear) Voice.stop();
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  void _send() {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    if (_hear) {
      Voice.stop();
      _hear = false;
    }
    if (widget.onTry != null) {
      widget.onTry!(t).then((ok) {
        if (ok && mounted) _c.clear();
      });
      return;
    }
    widget.onSubmit(t);
    _c.clear();
    if (!widget.multi) _f.requestFocus(); // 이어서 탁탁 적게
  }

  @override
  Widget build(BuildContext context) {
    final has = _c.text.trim().isNotEmpty;
    // 한 줄일 때 단추가 칸 한가운데 오도록 아래 여백을 글줄 높이에서 셈한다 (대표님 11-30: 중심이 안 맞음)
    final low = ((MediaQuery.textScalerOf(context).scale(15) * 1.45 + 18 - 34) / 2).clamp(0.0, 30.0);
    return Container(
      decoration: BoxDecoration(
        color: kField,
        border: widget.bare && !_hear ? null : Border.all(color: _hear ? kRed : (_f.hasFocus ? kInk : Color.lerp(kLineDark, kSub, 0.4)!), width: 1),
        borderRadius: BorderRadius.circular(widget.bare ? 14 : 9),
        boxShadow: kShadow,
      ),
      padding: EdgeInsets.fromLTRB(16, 4, 4 + low, 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: TextField(
            controller: _c,
            focusNode: _f,
            minLines: 1,
            maxLines: widget.multi ? 6 : 1,
            keyboardType: widget.multi ? TextInputType.multiline : TextInputType.text,
            textInputAction: widget.multi ? TextInputAction.newline : TextInputAction.done,
            onSubmitted: widget.multi ? null : (_) => _send(),
            style: TextStyle(fontSize: 15, height: 1.45, color: kInk),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              // 칸 높이를 90% 로, 글은 살짝 위로(한글이 줄 안에서 아래로 처져 보여서 — 대표님 11-30)
              contentPadding: const EdgeInsets.only(top: 8, bottom: 10),
              hintText: _hear ? tr('듣고 있어요… 말씀하세요') : widget.hint,
              hintMaxLines: 1,
              // 안내 글은 적는 글의 70% 크기로 (대표님 11-30)
              hintStyle: TextStyle(fontSize: 10.5, height: 15 * 1.45 / 10.5, color: _hear ? kRed : kMute, fontWeight: FontWeight.w300),
            ),
          ),
        ),
        if (widget.extra != null) Padding(padding: EdgeInsets.only(bottom: low, right: 4), child: SizedBox(height: 34, child: Center(child: widget.extra!))),
        if (widget.voice)
          Padding(
            padding: EdgeInsets.only(bottom: low, right: 6),
            child: GestureDetector(
              onTap: _mic,
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _hear ? kRed : kField, borderRadius: BorderRadius.circular(6)),
                child: _hear ? const Icon(Icons.stop_rounded, size: 22, color: Colors.white) : DkIcon('mic', size: 25, color: kSecInk),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: low),
          child: GestureDetector(
            onTap: _send,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 34,
              height: 34,
              // 파랗게 채우면 상자 머리 칸과 같아 보여 산만 → 흰 바탕에 파란 테두리(2)만 (대표님 11-30)
              alignment: Alignment.center,
              decoration: gSkin.sendFill
                  ? BoxDecoration(color: kField, borderRadius: BorderRadius.circular(6), border: Border.all(color: kBlue.withValues(alpha: has ? 1 : 0.7), width: 2))
                  : BoxDecoration(color: has ? kInk : kSoft, borderRadius: BorderRadius.circular(6)),
              child: Icon(Icons.arrow_upward_rounded, size: 19, color: gSkin.sendFill ? kBlue : (has ? kOnInk : kMute)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// 화면 제목: 굵은 말 + 가는 말, 오른쪽에 작은 것
class Head extends StatelessWidget {
  final String bold;
  final String thin;
  final Widget? right;
  const Head(this.bold, {super.key, this.thin = '', this.right});
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Text.rich(
            textScaler: TextScaler.noScaling,
            TextSpan(children: [
              TextSpan(text: bold, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 36, letterSpacing: -1.4)),
              if (thin.isNotEmpty) TextSpan(text: '  $thin', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 18, color: headSub(context), letterSpacing: -0.3)),
            ]),
            style: TextStyle(color: headInk(context), height: 1.1),
          ),
        ),
        if (right != null) right!,
      ]);
}

/// 비었을 때 한 줄
class Empty extends StatelessWidget {
  final String text;
  const Empty(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 34),
        child: Text(_ka(text), style: TextStyle(fontSize: 13.5, height: 1.5, color: kMute, fontWeight: FontWeight.w300)),
      );
}

/// 묶음 머리: 굵은 말 + 가는 말 + 선 (+ 오른쪽 「전체」)
class Sec extends StatelessWidget {
  final String label;
  final String thin;
  final String? more;
  final VoidCallback? onMore;
  final double top; // 위 여백 (상자 안에서는 작게)
  const Sec(this.label, {super.key, this.thin = '', this.more, this.onMore, this.top = 24});
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: 4),
        child: Row(children: [
          SecLabel(label, size: 13),
          if (thin.isNotEmpty) ...[
            const SizedBox(width: 7),
            Text(thin, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w300, color: kMute)),
          ],
          const SizedBox(width: 10),
          Expanded(child: Divider(height: 1, thickness: 1, color: kLine)),
          if (more != null)
            GestureDetector(
              onTap: onMore,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 10, top: 4, bottom: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(more!, style: TextStyle(fontSize: 11.5, color: kSub)),
                  Icon(Icons.chevron_right_rounded, size: 15, color: kSub),
                ]),
              ),
            ),
        ]),
      );
}

/// 켜고 끄는 작은 단추
class Toggle extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const Toggle({super.key, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 42,
            height: 24,
            padding: const EdgeInsets.all(3),
            alignment: on ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(color: on ? kInk : kOff, borderRadius: BorderRadius.circular(12)),
            child: Container(width: 18, height: 18, decoration: BoxDecoration(color: kPaper, shape: BoxShape.circle)),
          ),
        ),
      );
}

/// 묶음 제목 글자 (테마에 따라 색이 바뀌거나 옅은 상자에 담긴다)
class SecLabel extends StatelessWidget {
  final String label;
  final double size;
  const SecLabel(this.label, {super.key, this.size = 12.5});
  @override
  Widget build(BuildContext context) {
    final t = Text(label, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: kSecInk, letterSpacing: -0.3));
    if (!gSkin.secChip) return t;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(5)), child: t);
  }
}
